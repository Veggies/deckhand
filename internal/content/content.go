// Package content prepares embedded files for Docker. It gives every file the
// same line endings, permissions and times on every system, so the result does
// not depend on where Deckhand was built or runs.
package content

import (
	"archive/tar"
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"io"
	"io/fs"
	"path"
	"time"
)

// File is one file for a tar archive.
type File struct {
	Name string // slash-separated path inside the archive
	Data []byte
}

// Read returns the files below dir in fsys, in a fixed order, with their names
// placed below prefix. Text files get LF line endings.
func Read(fsys fs.FS, dir, prefix string) ([]File, error) {
	sub, err := fs.Sub(fsys, dir)
	if err != nil {
		return nil, err
	}
	var files []File
	err = fs.WalkDir(sub, ".", func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		data, err := fs.ReadFile(sub, p)
		if err != nil {
			return err
		}
		files = append(files, File{Name: path.Join(prefix, p), Data: lf(data)})
		return nil
	})
	if err != nil {
		return nil, err
	}
	if len(files) == 0 {
		return nil, fmt.Errorf("%s contains no files", dir)
	}
	return files, nil
}

// lf changes CRLF to LF in text. Data with a NUL byte is binary and stays as is.
func lf(data []byte) []byte {
	if bytes.IndexByte(data, 0) >= 0 {
		return data
	}
	return bytes.ReplaceAll(data, []byte("\r\n"), []byte("\n"))
}

// Hash identifies the names and content of files.
func Hash(files []File) string {
	h := sha256.New()
	for _, f := range files {
		fmt.Fprintf(h, "%d:%s%d:", len(f.Name), f.Name, len(f.Data))
		h.Write(f.Data)
	}
	return hex.EncodeToString(h.Sum(nil))
}

var fixedTime = time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)

// WriteTar writes files as a tar archive. Embedded files have no permission
// bits, so everything is owned by root and executable, which is also what
// `docker build` does with files from a Windows folder.
func WriteTar(w io.Writer, files []File) error {
	tw := tar.NewWriter(w)
	made := map[string]bool{".": true}
	var mkdir func(dir string) error
	mkdir = func(dir string) error {
		if made[dir] {
			return nil
		}
		if err := mkdir(path.Dir(dir)); err != nil {
			return err
		}
		made[dir] = true
		return tw.WriteHeader(&tar.Header{Typeflag: tar.TypeDir, Name: dir + "/", Mode: 0o755, ModTime: fixedTime})
	}
	for _, f := range files {
		if err := mkdir(path.Dir(f.Name)); err != nil {
			return err
		}
		h := &tar.Header{Typeflag: tar.TypeReg, Name: f.Name, Size: int64(len(f.Data)), Mode: 0o755, ModTime: fixedTime}
		if err := tw.WriteHeader(h); err != nil {
			return err
		}
		if _, err := tw.Write(f.Data); err != nil {
			return err
		}
	}
	return tw.Close()
}

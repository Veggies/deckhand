// Package store reads and writes the small JSON files that Deckhand keeps in
// the player's config folder.
package store

import (
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"time"
)

// Path returns the path of a file in Deckhand's config folder.
func Path(name string) (string, error) {
	dir, err := os.UserConfigDir()
	if err != nil {
		return "", err
	}
	return filepath.Join(dir, "deckhand", name), nil
}

// Damaged is the error for a file that exists but makes no sense.
type Damaged struct {
	Path string
	Kept string // where the damaged file is now
}

func (d *Damaged) Error() string {
	return fmt.Sprintf("%s is damaged. Deckhand kept it as %s", d.Path, d.Kept)
}

// Read fills v from path. check can refuse values that make no sense. A
// missing file is not an error and leaves v alone. A damaged file is renamed,
// so that writing path again cannot destroy it, and gives a *Damaged error.
// After any other error, the caller must not write path.
func Read(path string, v any, check func() error) error {
	data, err := os.ReadFile(path)
	if errors.Is(err, fs.ErrNotExist) {
		return nil
	}
	if err != nil {
		return err
	}
	err = json.Unmarshal(data, v)
	if err == nil && check != nil {
		err = check()
	}
	if err == nil {
		return nil
	}
	ext := filepath.Ext(path)
	base := strings.TrimSuffix(path, ext) + ".damaged-" + time.Now().Format("20060102-150405")
	kept := base + ext
	for i := 2; ; i++ {
		if _, err := os.Lstat(kept); errors.Is(err, fs.ErrNotExist) {
			break
		}
		kept = fmt.Sprintf("%s-%d%s", base, i, ext)
	}
	if err := os.Rename(path, kept); err != nil {
		return fmt.Errorf("the file is damaged and could not be renamed: %w", err)
	}
	return &Damaged{Path: path, Kept: kept}
}

// Write replaces path in one step, so a crash cannot leave half a file behind.
func Write(path string, v any) error {
	data, err := json.MarshalIndent(v, "", "  ")
	if err != nil {
		return err
	}
	dir := filepath.Dir(path)
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	f, err := os.CreateTemp(dir, filepath.Base(path)+".*.tmp")
	if err != nil {
		return err
	}
	_, err = f.Write(append(data, '\n'))
	if err == nil {
		err = f.Sync()
	}
	err = errors.Join(err, f.Close())
	if err == nil {
		err = os.Rename(f.Name(), path)
	}
	if err != nil {
		os.Remove(f.Name())
	}
	return err
}

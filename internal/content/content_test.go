package content

import (
	"archive/tar"
	"bytes"
	"io"
	"testing"
	"testing/fstest"
)

func read(t *testing.T, files map[string]string) []File {
	t.Helper()
	f := fstest.MapFS{}
	for name, data := range files {
		f["docker/"+name] = &fstest.MapFile{Data: []byte(data)}
	}
	got, err := Read(f, "docker", "")
	if err != nil {
		t.Fatal(err)
	}
	return got
}

func TestHash(t *testing.T) {
	base := Hash(read(t, map[string]string{"Dockerfile": "FROM a\nRUN b\n", "bin/x.sh": "echo\n"}))
	if base != Hash(read(t, map[string]string{"bin/x.sh": "echo\r\n", "Dockerfile": "FROM a\r\nRUN b\r\n"})) {
		t.Error("line endings change the hash")
	}
	for name, files := range map[string]map[string]string{
		"content":    {"Dockerfile": "FROM a\nRUN c\n", "bin/x.sh": "echo\n"},
		"name":       {"Dockerfile": "FROM a\nRUN b\n", "bin/y.sh": "echo\n"},
		"extra file": {"Dockerfile": "FROM a\nRUN b\n", "bin/x.sh": "echo\n", ".hidden": ""},
	} {
		if Hash(read(t, files)) == base {
			t.Errorf("a different %s gives the same hash", name)
		}
	}
}

func TestWriteTar(t *testing.T) {
	files := read(t, map[string]string{"a/b/run.sh": "x\r\ny\r\n", ".dockerignore": "z", "data.bin": "\x00\r\n"})
	var b bytes.Buffer
	if err := WriteTar(&b, files); err != nil {
		t.Fatal(err)
	}
	got := map[string]string{}
	for r := tar.NewReader(&b); ; {
		h, err := r.Next()
		if err == io.EOF {
			break
		}
		if err != nil {
			t.Fatal(err)
		}
		data, _ := io.ReadAll(r)
		got[h.Name] = string(data)
		if h.Mode != 0o755 {
			t.Errorf("%s has mode %o", h.Name, h.Mode)
		}
	}
	for name, want := range map[string]string{"a/": "", "a/b/": "", "a/b/run.sh": "x\ny\n", ".dockerignore": "z", "data.bin": "\x00\r\n"} {
		if data, ok := got[name]; !ok || data != want {
			t.Errorf("%s: got %q, %v", name, data, ok)
		}
	}
}

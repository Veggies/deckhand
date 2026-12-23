package settings

import (
	"os"
	"path/filepath"
	"testing"
)

func TestSaveAndLoad(t *testing.T) {
	path := filepath.Join(t.TempDir(), "deckhand", "settings.json")
	s, err := Load(path)
	if err != nil || s.HideMission {
		t.Fatalf("missing file: %+v, %v", s, err)
	}
	for _, hide := range []bool{true, false} {
		s.HideMission = hide
		if err := s.Save(); err != nil {
			t.Fatal(err)
		}
		if got, err := Load(path); err != nil || got.HideMission != hide {
			t.Fatalf("got %+v, %v, want %v", got, err, hide)
		}
	}
	os.WriteFile(path, []byte("{broken"), 0o644)
	if got, err := Load(path); err == nil || got == nil || got.HideMission {
		t.Fatalf("broken file: %+v, %v", got, err)
	}
}

package mission

import (
	"encoding/json"
	"io/fs"
	"os"
	"strings"
	"testing"
	"testing/fstest"
)

const goodDir = "docker/07-api-cant-find-db"

func fixture(t *testing.T) fstest.MapFS {
	t.Helper()
	src := os.DirFS("testdata/missions")
	out := fstest.MapFS{}
	err := fs.WalkDir(src, ".", func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		data, err := fs.ReadFile(src, p)
		out[p] = &fstest.MapFile{Data: data}
		return err
	})
	if err != nil {
		t.Fatal(err)
	}
	return out
}

func TestLoad(t *testing.T) {
	m, err := Load(fixture(t), goodDir)
	if err != nil {
		t.Fatal(err)
	}
	if m.Title() != "Docker Mission #7: The API can't find the database" || m.User != "root" || len(m.Hints) != 3 || len(m.Debrief.Fix[0].Parts) != 3 {
		t.Errorf("unexpected mission: %+v", m)
	}
	if _, err := fs.Stat(m.Files, "setup.sh"); err != nil {
		t.Error(err)
	}
}

func TestLoadReportsProblems(t *testing.T) {
	tests := []struct{ name, old, new, want string }{
		{"wrong id", "id: docker-07", "id: docker-08", `id is "docker-08" but track and number make it "docker-07"`},
		{"wrong number", "number: 7", "number: 21", "must be from 1 to 20"},
		{"wrong track", "track: docker", "track: podman", `track is "podman" but the folder is in "docker"`},
		{"wrong xp", "xp: 150", "xp: 100", "missions in this tier give 150"},
		{"two hints", "  - Run `docker inspect` on both containers.\n", "", "hints needs exactly 3 entries but has 2"},
		{"unknown field", "xp: 150", "xp: 150\nexperience: 1", "experience"},
		{"text became a map", "  - Run `docker inspect` on both containers.", "  - Run: this", "line "},
		{"empty answer", "answer: Docker only provides DNS for container names on networks you create.", "answer:", "debrief.answer is empty"},
		{"short part", "- [api, The container you're adding]", "- [api]", "part 3 must be [part, what it does]"},
		{"bad user", "xp: 150", "xp: 150\nuser: a b", `user "a b"`},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			f := fixture(t)
			file := f[goodDir+"/mission.yaml"]
			text := strings.ReplaceAll(string(file.Data), "\r\n", "\n")
			if !strings.Contains(text, tt.old) {
				t.Fatalf("the fixture does not contain %q", tt.old)
			}
			file.Data = []byte(strings.Replace(text, tt.old, tt.new, 1))
			_, err := Load(f, goodDir)
			if err == nil || !strings.Contains(err.Error(), tt.want) || !strings.Contains(err.Error(), goodDir+"/mission.yaml") {
				t.Errorf("got error %v, want it to name the file and contain %q", err, tt.want)
			}
		})
	}
	f := fixture(t)
	delete(f, goodDir+"/map.sh")
	if _, err := Load(f, goodDir); err == nil || !strings.Contains(err.Error(), "map.sh is missing") {
		t.Errorf("missing script: got %v", err)
	}
}

func TestLoadAllKeepsGoodMissions(t *testing.T) {
	f := fixture(t)
	f["ansible/02-empty/mission.yaml"] = &fstest.MapFile{}
	f["ansible/01-no-yaml/setup.sh"] = &fstest.MapFile{}
	missions, err := LoadAll(f)
	if len(missions) != 1 || missions[0].ID != "docker-07" {
		t.Errorf("got %d missions", len(missions))
	}
	for _, want := range []string{"ansible/02-empty/mission.yaml: the file is empty", "ansible/01-no-yaml/mission.yaml: the file does not exist"} {
		if err == nil || !strings.Contains(err.Error(), want) {
			t.Errorf("got error %v, want %q", err, want)
		}
	}
}

func TestJSON(t *testing.T) {
	m, err := Load(fixture(t), goodDir)
	if err != nil {
		t.Fatal(err)
	}
	data, err := m.JSON()
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(data), "<not> the default & bridge") {
		t.Error("characters were escaped")
	}
	var got map[string]any
	if err := json.Unmarshal(data, &got); err != nil {
		t.Fatal(err)
	}
	for _, key := range []string{"id", "track", "number", "name", "xp", "user", "briefing", "goals", "practise", "hints", "guide", "solution", "debrief"} {
		if _, ok := got[key]; !ok {
			t.Errorf("%s is missing", key)
		}
	}
	part := got["debrief"].(map[string]any)["fix"].([]any)[0].(map[string]any)["parts"].([]any)[2].([]any)
	if part[0] != "api" || got["number"] != 7.0 {
		t.Errorf("unexpected values: %v %v", part, got["number"])
	}
}

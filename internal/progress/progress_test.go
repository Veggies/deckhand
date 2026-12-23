package progress

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"deckhand/internal/mission"
	"deckhand/internal/store"
)

func m(track string, n int) *mission.Mission {
	return &mission.Mission{ID: mission.ID(track, n), Track: track, Number: n, XP: mission.TierOf(track, n).XP}
}

func TestLevel(t *testing.T) {
	for _, tt := range []struct{ xp, level, left int }{
		{0, 1, 500}, {100, 1, 400}, {499, 1, 1}, {500, 2, 500}, {950, 2, 50}, {1100, 3, 400},
	} {
		if level, left := Level(tt.xp); level != tt.level || left != tt.left {
			t.Errorf("%d XP: got level %d, %d left", tt.xp, level, left)
		}
	}
}

func TestTierXP(t *testing.T) {
	for n, want := range map[int]int{1: 100, 5: 100, 6: 150, 10: 150, 11: 200, 15: 200, 16: 300, 20: 300} {
		if got := mission.TierOf("docker", n).XP; got != want {
			t.Errorf("mission %d gives %d XP, want %d", n, got, want)
		}
	}
}

func TestFinishAndReload(t *testing.T) {
	path := filepath.Join(t.TempDir(), "deckhand", "progress.json")
	p, err := Load(path)
	if err != nil {
		t.Fatal(err)
	}
	other, _ := Load(path)               // a second Deckhand, started before anything was saved
	for i, want := range []int{100, 0} { // playing again gives nothing
		if got, err := p.Finish(m("docker", 1)); got != want || err != nil {
			t.Errorf("time %d: got %d XP, %v", i+1, got, err)
		}
	}
	if _, err := other.Finish(m("podman", 6)); err != nil {
		t.Fatal(err)
	}
	p, err = Load(path)
	if err != nil || p.XP() != 250 || p.Count("docker") != 1 || p.Count("podman") != 1 || p.LastTrack != "podman" {
		t.Errorf("after loading: %+v, %v", p, err)
	}
	if files, _ := filepath.Glob(filepath.Join(filepath.Dir(path), "*.tmp")); len(files) > 0 {
		t.Errorf("temporary files are left: %v", files)
	}
}

func TestDamagedFileIsKept(t *testing.T) {
	for name, content := range map[string]string{
		"half":     `{"version":1,"missions":{"docker-01":{"xp":1`,
		"empty":    ``,
		"no data":  `{"version":0}`,
		"negative": `{"version":1,"missions":{"docker-01":{"xp":-5}}}`,
		"zeros":    "\x00\x00\x00\x00",
	} {
		t.Run(name, func(t *testing.T) {
			path := filepath.Join(t.TempDir(), "progress.json")
			os.WriteFile(path, []byte(content), 0o644)
			p, err := Load(path)
			var damaged *store.Damaged
			if !errors.As(err, &damaged) || p.XP() != 0 {
				t.Fatalf("got %+v, %v", p, err)
			}
			if _, err := p.Finish(m("docker", 1)); err != nil {
				t.Fatal(err)
			}
			if kept, err := os.ReadFile(damaged.Kept); err != nil || string(kept) != content {
				t.Errorf("the damaged file was not kept: %q, %v", kept, err)
			}
			if p, err = Load(path); err != nil || p.XP() != 100 {
				t.Errorf("new progress was not saved: %+v, %v", p, err)
			}
		})
	}
}

func TestNewerFileIsNotTouched(t *testing.T) {
	path := filepath.Join(t.TempDir(), "progress.json")
	content := `{"version":2,"missions":{}}`
	os.WriteFile(path, []byte(content), 0o644)
	p, err := Load(path)
	if err == nil || !strings.Contains(err.Error(), "newer version") {
		t.Errorf("got %v", err)
	}
	p.Finish(m("docker", 1))
	if data, _ := os.ReadFile(path); string(data) != content {
		t.Errorf("the file was changed: %s", data)
	}
}

func TestNext(t *testing.T) {
	p, _ := Load("")
	all := []*mission.Mission{m("docker", 1), m("docker", 2), m("docker", 3), m("podman", 1), m("chef", 1)}
	check := func(track string, after *mission.Mission, want string) {
		t.Helper()
		got := ""
		if n := p.Next(all, track, after); n != nil {
			got = n.ID
		}
		if got != want {
			t.Errorf("got %q, want %q", got, want)
		}
	}
	check("docker", nil, "docker-01")
	check("podman", nil, "podman-01")
	check("", all[1], "docker-03")
	p.Finish(all[2])
	check("", all[1], "docker-01")
	p.Finish(all[0])
	p.Finish(all[1])
	check("docker", nil, "podman-01")
	check("", all[3], "chef-01")
	p.Finish(all[3])
	check("", all[4], "") // skipping the only one that is left
	p.Finish(all[4])
	check("docker", nil, "")
}

func TestSizes(t *testing.T) {
	total := mission.Size(mission.Combo)
	for _, track := range mission.Tracks {
		total += mission.Size(track)
	}
	if total != 50 || mission.Size(mission.Combo) != 10 {
		t.Errorf("%d missions, %d for Combo", total, mission.Size(mission.Combo))
	}
}

func TestComboOpens(t *testing.T) {
	p, _ := Load("")
	for i := 1; i <= 10; i++ {
		p.Finish(m("docker", i))
		if i < 10 {
			p.Finish(m("ansible", i))
		}
	}
	if p.ComboOpen() {
		t.Error("Combo is open with 9 missions in Ansible")
	}
	p.Finish(m("ansible", 10))
	if !p.ComboOpen() {
		t.Error("Combo is closed after 10 missions in each tool")
	}
}

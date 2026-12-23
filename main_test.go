package main

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"strings"
	"testing"
	"time"

	"deckhand/internal/content"
	"deckhand/internal/mission"
	"deckhand/internal/practice"
)

// TestEmbedded checks the real missions and images that go into the program.
func TestEmbedded(t *testing.T) {
	missions, err := mission.LoadAll(sub("missions"))
	if err != nil {
		t.Error(err)
	}
	if len(missions) == 0 {
		t.Error("no missions are embedded")
	}
	for _, m := range missions {
		if _, err := content.Read(sub("images"), m.Track, ""); err != nil {
			t.Errorf("%s has no practice image: %v", m.ID, err)
		}
	}
}

// TestRealMissions prepares every embedded mission the way the app does, all at
// the same time, and checks that validate fails before the solution and passes
// after it. The names start with deckhand-test- so it never touches a mission
// being played.
func TestRealMissions(t *testing.T) {
	if os.Getenv("DECKHAND_DOCKER_TESTS") == "" {
		t.Skip("set DECKHAND_DOCKER_TESTS=1 to run tests that use Docker")
	}
	missions, err := mission.LoadAll(sub("missions"))
	if err != nil {
		t.Fatal(err)
	}
	for _, m := range missions {
		t.Run(m.ID, func(t *testing.T) {
			t.Parallel()
			spec := practice.SpecFor(m, false)
			spec.Container = fmt.Sprintf("deckhand-test-app-%s-%d", m.ID, os.Getpid())
			engine := practice.New(sub("images"), sub("runtime"))
			t.Cleanup(func() {
				if err := engine.Close(); err != nil {
					t.Error(err)
				}
			})
			start := time.Now()
			step := practice.Step(-1)
			err := engine.Prepare(context.Background(), spec, func(s practice.Step, _ string) {
				if s != step {
					step = s
					t.Logf("%5.1fs step %d", time.Since(start).Seconds(), s)
				}
			})
			if err != nil {
				t.Fatal(err)
			}
			script := func(name string) string {
				out, err := exec.Command("docker", "exec", spec.Container, "bash", "/mission/"+name).Output()
				if err != nil {
					t.Fatalf("%s: %v", name, err)
				}
				return strings.TrimSpace(string(out))
			}
			allPass := strings.TrimSpace(strings.Repeat("pass\n", len(m.Goals)))
			before := script("validate.sh")
			if n := len(strings.Fields(before)); n != len(m.Goals) || before == allPass {
				t.Fatalf("validate before the solution printed %q for %d goals", before, len(m.Goals))
			}
			script("solution.sh")
			after := ""
			for range 8 { // services need time to settle
				if after = script("validate.sh"); after == allPass {
					t.Logf("%5.1fs passed", time.Since(start).Seconds())
					return
				}
				time.Sleep(2 * time.Second)
			}
			t.Errorf("validate after the solution printed %q", after)
		})
	}
}

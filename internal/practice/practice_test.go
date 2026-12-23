package practice

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"slices"
	"strings"
	"testing"
	"testing/fstest"
	"time"

	"deckhand/internal/mission"
)

func TestLeftovers(t *testing.T) {
	list := strings.Join([]string{
		"deckhand-docker-01 10",
		"deckhand-podman-12 20",
		"deckhand-chef-03",
		"deckhand-test-docker-99 10",
		"deckhand-docker-dev",
		"k8squest-control-plane",
		"my-deckhand-docker-01",
		"",
	}, "\n")
	got := leftovers(list, func(pid int) bool { return pid == 20 })
	if want := []string{"deckhand-docker-01", "deckhand-chef-03"}; !slices.Equal(got, want) {
		t.Errorf("got %v, want %v", got, want)
	}
}

func TestProcessAlive(t *testing.T) {
	if !processAlive(os.Getpid()) {
		t.Error("this process is reported as dead")
	}
	if processAlive(1<<22 - 7) {
		t.Skip("the unlikely process id is in use")
	}
}

func TestParseFinish(t *testing.T) {
	for out, want := range map[string]Finished{
		"hidden\npassed":  {Passed, true, true},
		"shown\nskip":     {Skip, true, false},
		"shown\nquit\n":   {Quit, true, false},
		"hidden":          {Lost, true, true},
		"shown\nnonsense": {Lost, true, false},
	} {
		if got := parseFinish(out); got != want {
			t.Errorf("%q: got %+v, want %+v", out, got, want)
		}
	}
}

func TestTerminalEnv(t *testing.T) {
	for _, tt := range []struct {
		env  map[string]string
		want string
	}{
		{map[string]string{}, "[TERM=xterm-256color]"},
		{map[string]string{"WT_SESSION": "x"}, "[TERM=xterm-256color COLORTERM=truecolor]"},
		{map[string]string{"TERM": "xterm-ghostty", "COLORTERM": "truecolor"}, "[TERM=xterm-ghostty COLORTERM=truecolor]"},
	} {
		if got := fmt.Sprint(terminalEnv(func(k string) string { return tt.env[k] })); got != tt.want {
			t.Errorf("got %s, want %s", got, tt.want)
		}
	}
}

func TestBuildLine(t *testing.T) {
	for in, want := range map[string]string{
		"#7 [3/5] RUN apk add bash":             "[3/5] RUN apk add bash",
		"#7 1.234 (1/4) Installing ncurses":     "(1/4) Installing ncurses",
		"#7 DONE 0.1s":                          "",
		"#5 sha256:abc 1.2MB / 3MB 0.1s":        "Downloading 1.2MB of 3MB",
		"#5 sha256:abc 3MB / 3MB 0.1s done":     "",
		"#7 0.5 10%\r#7 0.6 \x1b[32m20%\x1b[0m": "20%",
	} {
		if got := buildLine(in); got != want {
			t.Errorf("%q: got %q, want %q", in, got, want)
		}
	}
}

func TestDockerMissing(t *testing.T) {
	t.Setenv("PATH", t.TempDir())
	var p *Problem
	if err := Check(context.Background()); !errors.As(err, &p) || p.Title != "Docker isn't installed" {
		t.Errorf("got %v", err)
	}
}

func TestDockerNotRunning(t *testing.T) {
	requireDocker(t)
	t.Setenv("DOCKER_HOST", "tcp://127.0.0.1:1")
	var p *Problem
	if err := Check(context.Background()); !errors.As(err, &p) || p.Title != "Docker isn't running" {
		t.Errorf("got %v", err)
	}
}

func requireDocker(t *testing.T) {
	t.Helper()
	if os.Getenv("DECKHAND_DOCKER_TESTS") == "" {
		t.Skip("set DECKHAND_DOCKER_TESTS=1 to run tests that use Docker")
	}
}

// TestContainer runs a mission in a real container without the terminal. The
// names start with deckhand-test- so it never touches a mission being played.
func TestContainer(t *testing.T) {
	requireDocker(t)
	ctx := context.Background()
	if err := Check(ctx); err != nil {
		t.Fatal(err)
	}
	name := fmt.Sprintf("deckhand-test-app-%d", os.Getpid())
	spec := Spec{
		Mission: &mission.Mission{ID: "docker-07", Track: "docker", Number: 7, Files: crlf(t, "testdata/mission")},
		Image:   "deckhand/test-app:dev", Container: name, HideMission: true,
	}
	e := New(os.DirFS("testdata/images"), os.DirFS("testdata/runtime"))
	t.Cleanup(func() {
		if err := e.Close(); err != nil {
			t.Error(err)
		}
		docker(ctx, time.Minute, nil, "image", "rm", spec.Image)
	})

	var steps []Step
	report := func(s Step, line string) {
		if !slices.Contains(steps, s) {
			steps = append(steps, s)
		}
		if line != "" {
			t.Log(line)
		}
	}
	if err := e.Prepare(ctx, spec, report); err != nil {
		t.Fatal(err)
	}
	if want := []Step{StepImage, StepStart, StepReady, StepSetup}; !slices.Equal(steps, want) {
		t.Errorf("steps %v, want %v", steps, want)
	}
	validate := func(want string) {
		t.Helper()
		if out, err := docker(ctx, 15*time.Second, nil, "exec", name, "bash", "/mission/validate.sh"); err != nil || out != want {
			t.Errorf("validate gave %q, %v, want %q", out, err, want)
		}
	}
	in := func(script string) {
		t.Helper()
		if out, err := docker(ctx, 15*time.Second, nil, "exec", name, "sh", "-c", script); err != nil {
			t.Fatalf("%s: %v: %s", script, err, out)
		}
	}
	validate("fail")
	in("echo fixed >/work/state")
	validate("pass")
	if got := Finish(ctx, name); got != (Finished{Lost, true, true}) {
		t.Errorf("without a result: %+v", got)
	}
	in("rm /run/deckhand/hide-mission; echo passed >/run/deckhand/result")
	if got := Finish(ctx, name); got != (Finished{Passed, true, false}) {
		t.Errorf("after passing: %+v", got)
	}

	// A second start resets the mission and does not build the image again.
	built := false
	if err := e.Prepare(ctx, spec, func(s Step, line string) { built = built || line != "" }); err != nil {
		t.Fatal(err)
	}
	if built {
		t.Error("the unchanged image was built again")
	}
	validate("fail")

	if err := e.Remove(name); err != nil {
		t.Fatal(err)
	}
	if got := Finish(ctx, name); got.Outcome != Stopped {
		t.Errorf("after removal: %+v", got)
	}

	// Cancelling and failing leave no container behind.
	cancelled, cancel := context.WithCancel(ctx)
	err := e.Prepare(cancelled, spec, func(s Step, _ string) {
		if s == StepReady {
			cancel()
		}
	})
	if !errors.Is(err, context.Canceled) || Running(ctx, name) {
		t.Errorf("cancel: %v, running %v", err, Running(ctx, name))
	}
	broken := *spec.Mission
	broken.Files = fstest.MapFS{"setup.sh": {Data: []byte("echo the reason; exit 3")}}
	spec.Mission = &broken
	var p *Problem
	if err := e.Prepare(ctx, spec, report); !errors.As(err, &p) || p.Output != "the reason" || Running(ctx, name) {
		t.Errorf("failing setup: %v", err)
	}
}

// TestCancelBuild checks that cancelling a slow build returns quickly and also
// stops the build inside Docker.
func TestCancelBuild(t *testing.T) {
	requireDocker(t)
	marker := fmt.Sprintf("slow-%d", time.Now().UnixNano())
	e := New(fstest.MapFS{"docker/Dockerfile": {Data: []byte("FROM bash:5.3\nRUN echo " + marker + " && sleep 25 && echo end\n")}}, os.DirFS("testdata/runtime"))
	spec := Spec{Mission: &mission.Mission{Track: "docker"}, Image: "deckhand/test-cancel:dev", Container: "deckhand-test-cancel"}
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	var cancelled time.Time
	err := e.Prepare(ctx, spec, func(_ Step, line string) {
		if line == marker {
			cancelled = time.Now()
			cancel()
		}
	})
	if !errors.Is(err, context.Canceled) || cancelled.IsZero() || time.Since(cancelled) > 5*time.Second {
		t.Fatalf("err %v, %v after cancelling", err, time.Since(cancelled))
	}
	time.Sleep(28 * time.Second)
	if _, err := docker(context.Background(), 20*time.Second, nil, "image", "inspect", spec.Image); err == nil {
		docker(context.Background(), time.Minute, nil, "image", "rm", spec.Image)
		t.Error("the build went on after it was cancelled")
	}
}

// crlf returns the folder with Windows line endings, as a checkout on Windows
// can have them.
func crlf(t *testing.T, dir string) fs.FS {
	t.Helper()
	out := fstest.MapFS{}
	files, err := os.ReadDir(dir)
	if err != nil {
		t.Fatal(err)
	}
	for _, f := range files {
		data, err := os.ReadFile(dir + "/" + f.Name())
		if err != nil {
			t.Fatal(err)
		}
		data = bytes.ReplaceAll(data, []byte("\r\n"), []byte("\n"))
		out[f.Name()] = &fstest.MapFile{Data: bytes.ReplaceAll(data, []byte("\n"), []byte("\r\n"))}
	}
	return out
}

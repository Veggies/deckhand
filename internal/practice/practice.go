// Package practice builds, starts, reads and removes practice containers. It
// runs the docker command, so it works with every setup the player's own
// docker command works with.
package practice

import (
	"bufio"
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"os/exec"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"time"

	"deckhand/internal/content"
	"deckhand/internal/mission"
)

const (
	label     = "deckhand=1"
	hashLabel = "deckhand.hash"
	pidLabel  = "deckhand.pid"

	readyLimit = 60 * time.Second
	setupLimit = 2 * time.Minute
)

// Problem is an error with text for the player.
type Problem struct {
	Title  string
	Text   string
	Output string // the last lines a command printed, if they help
}

func (p *Problem) Error() string {
	s := p.Title + ". " + p.Text
	if p.Output != "" {
		s += "\n\n" + p.Output
	}
	return s
}

// Step is one part of the preparation.
type Step int

// The steps, in the order they run.
const (
	StepImage Step = iota
	StepStart
	StepReady
	StepSetup
	StepCount
)

// Spec says which container to prepare.
type Spec struct {
	Mission     *mission.Mission
	Image       string
	Container   string
	HideMission bool
}

// SpecFor returns the spec for playing m.
func SpecFor(m *mission.Mission, hideMission bool) Spec {
	return Spec{
		Mission:     m,
		Image:       "deckhand/" + m.Track + ":dev",
		Container:   fmt.Sprintf("deckhand-%s-%02d", m.Track, m.Number),
		HideMission: hideMission,
	}
}

// Engine runs practice containers.
type Engine struct {
	images  fs.FS // holds one folder per track
	runtime fs.FS

	mu     sync.Mutex // one preparation or removal at a time
	active map[string]bool
}

// New returns an engine. images holds one folder per track, and runtime holds
// the files for /opt/deckhand.
func New(images, runtime fs.FS) *Engine {
	return &Engine{images: images, runtime: runtime, active: map[string]bool{}}
}

func command(ctx context.Context, args ...string) *exec.Cmd {
	cmd := exec.CommandContext(ctx, "docker", args...)
	cmd.Cancel = func() error { return stop(cmd.Process) }
	cmd.WaitDelay = 2 * time.Second // a child of docker can hold the pipes open
	return cmd
}

// docker runs a docker command with a time limit and returns its output. On
// failure the output includes what the command printed as errors.
func docker(ctx context.Context, limit time.Duration, stdin io.Reader, args ...string) (string, error) {
	ctx, cancel := context.WithTimeout(ctx, limit)
	defer cancel()
	cmd := command(ctx, args...)
	var out, errOut bytes.Buffer
	cmd.Stdin, cmd.Stdout, cmd.Stderr = stdin, &out, &errOut
	err := cmd.Run()
	if err != nil {
		if ctx.Err() != nil {
			err = ctx.Err()
		}
		return strings.TrimSpace(out.String() + "\n" + errOut.String()), err
	}
	return strings.TrimSpace(out.String()), nil
}

// Check returns a Problem when missions cannot run on this computer.
func Check(ctx context.Context) error {
	if _, err := exec.LookPath("docker"); err != nil {
		return &Problem{
			Title: "Docker isn't installed",
			Text:  "Deckhand couldn't find the `docker` command. Install Docker from https://docs.docker.com/get-started/get-docker/ and start it. Then open a new terminal and run `deckhand` again.",
		}
	}
	out, err := docker(ctx, 20*time.Second, nil, "version", "--format", "{{.Server.Os}}")
	switch {
	case ctx.Err() != nil:
		return ctx.Err()
	case errors.Is(err, context.DeadlineExceeded):
		return &Problem{
			Title: "Docker isn't running",
			Text:  "Docker didn't answer in 20 seconds. If you just started it then give it a minute and try again.",
		}
	case err != nil && strings.Contains(strings.ToLower(out), "permission denied"):
		return &Problem{
			Title:  "Docker refused the connection",
			Text:   "Your user isn't allowed to use Docker. If you're on Linux you can fix that with the steps at https://docs.docker.com/engine/install/linux-postinstall/",
			Output: tail(out, 4),
		}
	case err != nil:
		return &Problem{
			Title:  "Docker isn't running",
			Text:   "Start Docker and give it a minute. Then try again.",
			Output: tail(out, 4),
		}
	case out != "linux":
		return &Problem{
			Title: "Docker is using Windows containers",
			Text:  "The missions need Linux containers. Right-click the Docker icon in the taskbar and choose \"Switch to Linux containers\". Then try again.",
		}
	}
	return nil
}

// ownName includes Podman and Chef, because older versions had those tracks.
var ownName = regexp.MustCompile(`^deckhand-(docker|podman|ansible|chef|combo)-\d\d$`)

// CleanUp removes practice containers that a crashed run left behind. It keeps
// containers that belong to another Deckhand that is still open.
func (e *Engine) CleanUp(ctx context.Context) error {
	e.mu.Lock()
	defer e.mu.Unlock()
	out, err := docker(ctx, 20*time.Second, nil, "ps", "-a", "--filter", "label="+label,
		"--format", `{{.Names}} {{.Label "`+pidLabel+`"}}`)
	if err != nil {
		return fmt.Errorf("docker ps: %w: %s", err, out)
	}
	for _, name := range leftovers(out, processAlive) {
		if err := remove(name); err != nil {
			return err
		}
	}
	return nil
}

// leftovers reads lines of "name pid" and returns the names to remove.
func leftovers(list string, alive func(int) bool) []string {
	var names []string
	for line := range strings.Lines(list) {
		f := strings.Fields(line)
		if len(f) == 0 || !ownName.MatchString(f[0]) {
			continue
		}
		if len(f) > 1 {
			if pid, err := strconv.Atoi(f[1]); err == nil && alive(pid) {
				continue
			}
		}
		names = append(names, f[0])
	}
	return names
}

// Prepare gets the container for s ready to play. It calls report when a step
// starts and again with each line of output worth showing. When it fails or
// ctx is cancelled, no container is left behind.
func (e *Engine) Prepare(ctx context.Context, s Spec, report func(step Step, line string)) error {
	e.mu.Lock()
	defer e.mu.Unlock()

	report(StepImage, "")
	if err := e.ensureImage(ctx, s, func(line string) { report(StepImage, line) }); err != nil {
		return err
	}
	files, err := e.files(s)
	if err != nil {
		return err
	}
	if err := ctx.Err(); err != nil {
		return err
	}
	report(StepStart, "")
	if err := e.start(s); err != nil {
		return err
	}
	report(StepReady, "")
	err = waitReady(ctx, s.Container)
	if err == nil {
		report(StepSetup, "")
		err = setUp(ctx, s, files)
	}
	if err == nil {
		err = ctx.Err()
	}
	if err != nil {
		if remove(s.Container) == nil {
			delete(e.active, s.Container)
		}
	}
	return err
}

func (e *Engine) ensureImage(ctx context.Context, s Spec, line func(string)) error {
	files, err := content.Read(e.images, s.Mission.Track, "")
	if err != nil {
		return fmt.Errorf("practice image for %s: %w", s.Mission.Track, err)
	}
	hash := content.Hash(files)
	have, err := docker(ctx, 20*time.Second, nil, "image", "inspect", "--format", `{{index .Config.Labels "`+hashLabel+`"}}`, s.Image)
	if err == nil && have == hash {
		return nil
	}
	if ctx.Err() != nil {
		return ctx.Err()
	}

	line("Building the practice image. The first time takes a few minutes.")
	var buildContext bytes.Buffer
	if err := content.WriteTar(&buildContext, files); err != nil {
		return err
	}
	cmd := command(ctx, "build", "--progress=plain", "--label", label, "--label", hashLabel+"="+hash, "-t", s.Image, "-")
	cmd.Stdin = &buildContext
	r, w := io.Pipe()
	cmd.Stdout, cmd.Stderr = w, w
	var output []string
	done := make(chan struct{})
	go func() {
		defer close(done)
		sc := bufio.NewScanner(r)
		sc.Buffer(nil, 1<<20)
		for sc.Scan() {
			l := buildLine(sc.Text())
			if l == "" {
				continue
			}
			line(l)
			if strings.HasPrefix(l, Downloading) {
				continue
			}
			output = append(output, l)
			if len(output) > 200 {
				output = output[100:]
			}
		}
		io.Copy(io.Discard, r) // a line over the limit must not block docker
	}()
	err = cmd.Run()
	w.Close()
	<-done
	if ctx.Err() != nil {
		return ctx.Err()
	}
	if err != nil {
		return &Problem{
			Title:  "Deckhand couldn't build the practice image",
			Text:   "You need to be online for this. Check your connection and try again. Here's the end of the `docker build` output:",
			Output: tail(strings.Join(output, "\n"), 12),
		}
	}
	return nil
}

// Downloading starts the lines that show how far a download is. Each one
// replaces the one before it.
const Downloading = "Downloading "

var (
	layerSize   = regexp.MustCompile(`^sha256:\S+ (\S+) / (\S+)( [0-9.]+s)?$`)
	buildPrefix = regexp.MustCompile(`^#\d+ (\d+\.\d+ )?`)
	buildNoise  = regexp.MustCompile(`^(DONE|CACHED|transferring|sha256:|\.\.\.$)`)
	escapes     = regexp.MustCompile("\x1b\\[[0-9;?]*[A-Za-z]")
)

// buildLine removes BuildKit's numbering, and returns "" for lines that tell
// the player nothing.
func buildLine(s string) string {
	s = escapes.ReplaceAllString(s, "")
	if i := strings.LastIndexByte(strings.TrimRight(s, "\r"), '\r'); i >= 0 {
		s = s[i+1:]
	}
	s = strings.TrimSpace(buildPrefix.ReplaceAllString(s, ""))
	if size := layerSize.FindStringSubmatch(s); size != nil {
		return Downloading + size[1] + " of " + size[2]
	}
	if buildNoise.MatchString(s) {
		return ""
	}
	return strings.ReplaceAll(s, "\t", " ")
}

// files returns everything that is copied into the container.
func (e *Engine) files(s Spec) ([]content.File, error) {
	if _, err := fs.Stat(e.runtime, "start.sh"); err != nil {
		return nil, errors.New("runtime/start.sh is missing from this build of Deckhand")
	}
	files, err := content.Read(e.runtime, ".", "opt/deckhand")
	if err != nil {
		return nil, err
	}
	missionFiles, err := content.Read(s.Mission.Files, ".", "mission")
	if err != nil {
		return nil, err
	}
	json, err := s.Mission.JSON()
	if err != nil {
		return nil, err
	}
	files = append(files, missionFiles...)
	return append(files, content.File{Name: "mission/mission.json", Data: json}), nil
}

// start does not take a context. Stopping docker halfway could leave a
// container that nobody knows about.
func (e *Engine) start(s Spec) error {
	ctx := context.Background()
	out, err := docker(ctx, 20*time.Second, nil, "container", "inspect", "--format",
		`{{index .Config.Labels "deckhand"}} {{index .Config.Labels "`+pidLabel+`"}}`, s.Container)
	if err == nil {
		f := strings.Fields(out)
		if len(f) == 0 || f[0] != "1" {
			return &Problem{
				Title: "The name " + s.Container + " is taken",
				Text:  fmt.Sprintf("Deckhand needs the container name `%s` but you already have a container called that. Rename or remove it and try again.", s.Container),
			}
		}
		if len(f) > 1 {
			if pid, err := strconv.Atoi(f[1]); err == nil && pid != os.Getpid() && processAlive(pid) {
				return &Problem{
					Title: "This mission is already open",
					Text:  fmt.Sprintf("Another Deckhand (process %d) is using the container `%s`. Quit the mission there and try again.", pid, s.Container),
				}
			}
		}
		if err := remove(s.Container); err != nil {
			return err
		}
	}
	e.active[s.Container] = true
	out, err = docker(ctx, 2*time.Minute, nil, "run", "-d", "--privileged", "--pull=never",
		"--label", label, "--label", fmt.Sprintf("%s=%d", pidLabel, os.Getpid()),
		"--name", s.Container, s.Image)
	if err != nil {
		// docker run can fail after creating the container. A name conflict is
		// different: that container belongs to something else.
		if strings.Contains(out, "already in use") || remove(s.Container) == nil {
			delete(e.active, s.Container)
		}
		return &Problem{
			Title:  "The practice container didn't start",
			Text:   "Here's what `docker run` printed:",
			Output: tail(out, 8),
		}
	}
	return nil
}

func waitReady(ctx context.Context, container string) error {
	deadline := time.Now().Add(readyLimit)
	for {
		if _, err := docker(ctx, 15*time.Second, nil, "exec", container, "deckhand-ready"); err == nil {
			return nil
		}
		if ctx.Err() != nil {
			return ctx.Err()
		}
		running := Running(ctx, container)
		if !running || time.Now().After(deadline) {
			text := "The practice container still wasn't ready after 60 seconds. Try again. Here's the end of its log:"
			if !running {
				text = "The practice container stopped while it was starting. Try again. Here's the end of its log:"
			}
			logs, _ := docker(context.Background(), 15*time.Second, nil, "logs", "--tail", "10", container)
			return &Problem{Title: "The mission didn't start", Text: text, Output: tail(logs, 10)}
		}
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(500 * time.Millisecond):
		}
	}
}

func setUp(ctx context.Context, s Spec, files []content.File) error {
	// /run can be a tmpfs, which docker cp cannot write to, so the state folder
	// is created from inside the container.
	script := "mkdir -p /mission /opt/deckhand /run/deckhand"
	if s.HideMission {
		script += " && touch /run/deckhand/hide-mission"
	}
	if out, err := docker(ctx, 30*time.Second, nil, "exec", s.Container, "sh", "-c", script); err != nil {
		return setUpProblem(ctx, "Deckhand couldn't create its folders in the practice container.", out)
	}
	var archive bytes.Buffer
	if err := content.WriteTar(&archive, files); err != nil {
		return err
	}
	if out, err := docker(ctx, time.Minute, &archive, "cp", "-", s.Container+":/"); err != nil {
		return setUpProblem(ctx, "Deckhand couldn't copy the mission into the practice container.", out)
	}
	if out, err := docker(ctx, setupLimit, nil, "exec", s.Container, "bash", "/mission/setup.sh"); err != nil {
		text := "The mission's setup.sh failed. Try again. Here's the end of its output:"
		if errors.Is(err, context.DeadlineExceeded) {
			text = "The mission's setup.sh didn't finish in 2 minutes. Try again. Here's the end of its output:"
		}
		return setUpProblem(ctx, text, out)
	}
	return nil
}

func setUpProblem(ctx context.Context, text, output string) error {
	if ctx.Err() != nil {
		return ctx.Err()
	}
	return &Problem{Title: "The mission didn't start", Text: text, Output: tail(output, 10)}
}

// Shell returns the command that gives the player the mission terminal.
func Shell(container string) *exec.Cmd {
	args := []string{"exec", "-it"}
	for _, v := range terminalEnv(os.Getenv) {
		args = append(args, "-e", v)
	}
	cmd := exec.Command("docker", append(args, container, "bash", "/opt/deckhand/start.sh")...)
	// docker needs the real console, not a reader that wraps it.
	cmd.Stdin, cmd.Stdout, cmd.Stderr = os.Stdin, os.Stdout, os.Stderr
	return cmd
}

// terminalEnv describes the player's terminal. Windows sets neither variable,
// but Windows 10 consoles understand xterm-256color.
func terminalEnv(getenv func(string) string) []string {
	term, color := getenv("TERM"), getenv("COLORTERM")
	if term == "" || term == "dumb" {
		term = "xterm-256color"
	}
	if color == "" && getenv("WT_SESSION") != "" {
		color = "truecolor"
	}
	env := []string{"TERM=" + term}
	if color != "" {
		env = append(env, "COLORTERM="+color)
	}
	return env
}

// Outcome says how a mission terminal ended.
type Outcome string

// The outcomes. Passed, Skip and Quit are the words in /run/deckhand/result.
const (
	Passed  Outcome = "passed"
	Skip    Outcome = "skip"
	Quit    Outcome = "quit"
	Lost    Outcome = "lost"    // the terminal closed but the container still runs
	Stopped Outcome = "stopped" // the container does not run any more
)

// Finished is the state after the mission terminal ended.
type Finished struct {
	Outcome     Outcome
	StateKnown  bool // false when the container could not be read
	HideMission bool
}

// Finish reads how the mission terminal ended.
func Finish(ctx context.Context, container string) Finished {
	out, err := docker(ctx, 20*time.Second, nil, "exec", container, "sh", "-c",
		`if [ -e /run/deckhand/hide-mission ]; then echo hidden; else echo shown; fi; cat /run/deckhand/result 2>/dev/null || true`)
	if err != nil {
		if Running(ctx, container) {
			return Finished{Outcome: Lost}
		}
		return Finished{Outcome: Stopped}
	}
	return parseFinish(out)
}

func parseFinish(out string) Finished {
	f := Finished{Outcome: Lost, StateKnown: true}
	words := strings.Fields(out)
	if len(words) > 0 {
		f.HideMission = words[0] == "hidden"
	}
	if len(words) > 1 {
		switch o := Outcome(words[1]); o {
		case Passed, Skip, Quit:
			f.Outcome = o
		}
	}
	return f
}

// Running reports whether the container runs.
func Running(ctx context.Context, container string) bool {
	out, err := docker(ctx, 20*time.Second, nil, "container", "inspect", "--format", "{{.State.Running}}", container)
	return err == nil && out == "true"
}

// Remove deletes a container this engine started.
func (e *Engine) Remove(container string) error {
	e.mu.Lock()
	defer e.mu.Unlock()
	if !e.active[container] {
		return nil
	}
	if err := remove(container); err != nil {
		return err
	}
	delete(e.active, container)
	return nil
}

// Close waits for a preparation or removal that is still running, then removes
// the containers that are left. Cancel the preparation first.
func (e *Engine) Close() error {
	e.mu.Lock()
	defer e.mu.Unlock()
	var errs []error
	for c := range e.active {
		errs = append(errs, remove(c))
	}
	clear(e.active)
	return errors.Join(errs...)
}

func remove(container string) error {
	out, err := docker(context.Background(), time.Minute, nil, "rm", "-f", "-v", container)
	if err != nil && !strings.Contains(out, "No such container") {
		return fmt.Errorf("docker rm -f -v %s: %w: %s", container, err, out)
	}
	return nil
}

// tail returns the last n lines of s, without empty lines.
func tail(s string, n int) string {
	var lines []string
	for l := range strings.Lines(escapes.ReplaceAllString(s, "")) {
		if l = strings.TrimRight(l, "\r\n \t"); l != "" {
			lines = append(lines, strings.ReplaceAll(l, "\t", "  "))
		}
	}
	return strings.Join(lines[max(0, len(lines)-n):], "\n")
}

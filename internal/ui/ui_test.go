package ui

import (
	"bytes"
	"context"
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"slices"
	"strings"
	"sync"
	"testing"
	"time"

	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"
	"github.com/charmbracelet/colorprofile"
	"github.com/charmbracelet/x/ansi"

	"deckhand/internal/mission"
	"deckhand/internal/practice"
	"deckhand/internal/progress"
	"deckhand/internal/scene"
	"deckhand/internal/settings"
)

func fixture(t *testing.T) *mission.Mission {
	t.Helper()
	m, err := mission.Load(os.DirFS("../mission/testdata/missions"), "docker/07-api-cant-find-db")
	if err != nil {
		t.Fatal(err)
	}
	return m
}

func inOrder(t *testing.T, text string, parts ...string) {
	t.Helper()
	for _, p := range parts {
		i := strings.Index(text, p)
		if i < 0 {
			t.Fatalf("%q is missing or out of order in:\n%s", p, text)
		}
		text = text[i+len(p):]
	}
}

func TestDebriefText(t *testing.T) {
	m := fixture(t)
	m.Debrief.Fix = append(m.Debrief.Fix, mission.Fix{
		Command: "docker run -d --name a-very-long-container-name --network data-net --restart unless-stopped example/image:1.2.3",
		Parts:   [][]string{{"`--restart unless-stopped` and `--name`", "Second table"}},
	})
	for _, width := range []int{76, 40, 30} {
		text := ansi.Strip(debriefText(m, width))
		for line := range strings.SplitSeq(text, "\n") {
			if w := lipgloss.Width(line); w > width {
				t.Errorf("width %d: line of %d: %q", width, w, line)
			}
		}
		if strings.Contains(text, "`") || strings.Contains(text, hyphen) {
			t.Errorf("width %d: backticks or stand-ins are visible:\n%s", width, text)
		}
	}
	text := ansi.Strip(debriefText(m, 76))
	inOrder(t, text,
		"What broke\n", "different Docker networks",
		"The fix\n", "docker network connect data-net api\n", "Part ", "│ What it does",
		"docker network connect │ Adds a container to a network", "data-net", "api",
		"docker run -d", "Part ", "--restart unless-stopped", "Second table",
		"api stays on its old network too",
		"Where it happens\n", "Interview question\n", "default bridge", "Answer\n", "Docker only provides DNS")
	t.Log("\n" + text)
}

func TestProse(t *testing.T) {
	got := ansi.Strip(prose("One `two\nthree` four.\n\nNext\n- item\n- other", 40))
	if want := "One two three four.\n\nNext\n- item\n- other"; got != want {
		t.Errorf("got %q, want %q", got, want)
	}
	if got := ansi.Strip(prose("- a long item that wraps", 14)); got != "- a long item\n  that wraps" {
		t.Errorf("a wrapped bullet is not indented: %q", got)
	}
	if got := ansi.Strip(prose("connect it to `data-net` now", 18)); got != "connect it to\ndata-net now" {
		t.Errorf("a name was split: %q", got)
	}
}

func key(s string) tea.KeyPressMsg {
	switch s {
	case "enter":
		return tea.KeyPressMsg{Code: tea.KeyEnter}
	case "esc":
		return tea.KeyPressMsg{Code: tea.KeyEscape}
	case "down":
		return tea.KeyPressMsg{Code: tea.KeyDown}
	case "tab":
		return tea.KeyPressMsg{Code: tea.KeyTab}
	case "right":
		return tea.KeyPressMsg{Code: tea.KeyRight}
	case "left":
		return tea.KeyPressMsg{Code: tea.KeyLeft}
	case "end":
		return tea.KeyPressMsg{Code: tea.KeyEnd}
	}
	return tea.KeyPressMsg{Code: rune(s[0]), Text: s}
}

func checkFrame(t *testing.T, a *App) string {
	t.Helper()
	v := a.View()
	if v.MouseMode != tea.MouseModeNone {
		t.Error("the app uses the mouse")
	}
	view := ansi.Strip(v.Content)
	lines := strings.Split(view, "\n")
	if len(lines) != a.height {
		t.Errorf("the screen has %d lines, want %d", len(lines), a.height)
	}
	for _, l := range lines {
		if lipgloss.Width(l) > a.width {
			t.Errorf("line is wider than the screen: %q", l)
		}
	}
	return view
}

type fakeEngine struct {
	calls []string
	err   error
}

func (f *fakeEngine) CleanUp(context.Context) error {
	f.calls = append(f.calls, "cleanup")
	return nil
}
func (f *fakeEngine) Prepare(_ context.Context, s practice.Spec, report func(practice.Step, string)) error {
	f.calls = append(f.calls, "prepare "+s.Container)
	return f.err
}
func (f *fakeEngine) Remove(c string) error {
	f.calls = append(f.calls, "remove "+c)
	return nil
}

func newTestApp(t *testing.T, e *fakeEngine) (*App, *settings.Settings) {
	t.Helper()
	first, second := fixture(t), fixture(t)
	second.Number, second.ID, second.Name = 8, "docker-08", "Where did my data go?"
	s, err := settings.Load(filepath.Join(t.TempDir(), "settings.json"))
	if err != nil {
		t.Fatal(err)
	}
	p, err := progress.Load(filepath.Join(t.TempDir(), "progress.json"))
	if err != nil {
		t.Fatal(err)
	}
	a := New(Config{Engine: e, Settings: s, Progress: p, Missions: []*mission.Mission{first, second}})
	a.check = func(context.Context) error { return nil }
	return a, s
}

// send gives msg to the app and follows the navigation it causes. It runs the
// commands one after the other, and leaves out the mission terminal, which
// Bubble Tea would run.
func send(a *App, msg tea.Msg) {
	run(a, a.update(msg))
}

func run(a *App, cmd tea.Cmd) {
	if cmd == nil {
		return
	}
	switch msg := cmd().(type) {
	case nil:
	case tea.BatchMsg:
		for _, c := range msg {
			run(a, c)
		}
	case tea.QuitMsg:
		a.first = msg // for the tests to see
	case startMsg, homeMsg, worldMsg, listMsg, briefingMsg, leaveMsg, animationMsg, removedMsg, checkedMsg, recheckMsg, preparedMsg:
		send(a, msg)
	}
}

// startSession puts the app where it is when a mission terminal closes.
func startSession(a *App, m *mission.Mission) {
	a.cancel = func() {}
	a.updates = make(chan progressMsg)
	close(a.updates)
	a.spec = practice.SpecFor(m, false)
	a.show(newPreparing(a, m))
}

func finish(a *App, f practice.Finished) { send(a, finishedMsg{session: a.session, result: f}) }

func TestToolsCourseListAndBriefing(t *testing.T) {
	a, _ := newTestApp(t, &fakeEngine{})
	inOrder(t, checkFrame(t, a), "Deckhand", "Level 1", "0 XP, 500 to level 2", "0 of 20 missions complete", "Docker", "0/20", "Ansible", "Podman", "Chef", "Coming soon", "Esc Quit")
	send(a, key("right"))
	send(a, key("enter"))
	if a.screen != a.home {
		t.Error("a course that comes later can be opened")
	}
	send(a, key("left"))
	send(a, key("enter"))
	inOrder(t, checkFrame(t, a), "Docker", "Level 1", "Basics", "Building", "Real use", "Troubleshooting", "0/5", "Next mission  Docker 7, The API can't find the database", "Enter", "Tab All missions", "Esc Tools")
	send(a, key("enter"))
	inOrder(t, checkFrame(t, a), "Docker Mission #7: The API can't find the database", "What's broken", "The shop's website", "Start mission", "Esc Back")
	send(a, key("esc"))
	if a.screen != a.world {
		t.Error("Esc does not go back to the course")
	}
	send(a, key("tab"))
	inOrder(t, checkFrame(t, a), "Docker", "0/20", "Level 1, 0 XP", "Basics", "100 XP each", "The API can't", "Next", "2 of 20 ready, 18 coming")
	send(a, key("down"))
	send(a, key("enter"))
	inOrder(t, checkFrame(t, a), "Docker Mission #8: Where did my data go?")
	send(a, key("esc"))
	if a.screen != a.list {
		t.Error("Esc does not go back to the list")
	}
	send(a, key("down")) // mission 9 is not ready
	send(a, key("enter"))
	if a.screen != a.list || !strings.Contains(checkFrame(t, a), "Not ready yet") {
		t.Error("a mission that is not ready can be opened")
	}
}

func TestCopy(t *testing.T) {
	a, _ := newTestApp(t, &fakeEngine{})
	got := ""
	a.clipboard = func(s string) error { got = s; return nil }
	press := func() {
		t.Helper()
		got = ""
		cmd := a.screen.update(key("c"))
		if cmd == nil {
			t.Fatal("C does nothing")
		}
		for _, c := range cmd().(tea.BatchMsg) {
			c()
		}
		if strings.ContainsAny(got, "\x1b`") || strings.Contains(got, hyphen) {
			t.Errorf("not plain text: %q", got)
		}
	}
	m := a.missions[0]
	send(a, briefingMsg{m})
	inOrder(t, checkFrame(t, a), "Esc Back")
	press()
	inOrder(t, got, plain(m.Title())+"\n\nWhat's broken\n", "\n\nGoals\n- ")
	if strings.Contains(got, "ractice") {
		t.Error("the briefing gives away what the player practices")
	}
	if n := len(strings.Split(got, "\n")); n > 20 {
		t.Errorf("the text is wrapped into %d lines:\n%s", n, got)
	}
	a.show(newComplete(a, m, nil, 0, ""))
	press()
	inOrder(t, got, "What broke\n", "The fix\n", "Where it happens\n", "Interview question\n", "Answer\n", "You practiced\n- ")
	a.show(newMessage(a, "Title", "Some text", "the output", action{}, action{"esc", "Esc", "Back", homeMsg{}}))
	press()
	if got != "Title\n\nSome text\n\nthe output\n" {
		t.Errorf("got %q", got)
	}
}

func TestAround(t *testing.T) {
	const w, h = 6, 4
	seen := map[[2]int]bool{}
	px, py := 0, 1
	for i := range 2*(w+h) - 4 {
		x, y, _, _ := around(i, w, h)
		if x < 0 || y < 0 || x >= w || y >= h || (x-px)*(x-px)+(y-py)*(y-py) != 1 || seen[[2]int{x, y}] {
			t.Fatalf("pixel %d is at %d, %d after %d, %d", i, x, y, px, py)
		}
		seen[[2]int{x, y}] = true
		px, py = x, y
	}
}

func BenchmarkHome(b *testing.B) {
	p, _ := progress.Load("")
	a := New(Config{Settings: &settings.Settings{}, Progress: p})
	a.width, a.height = 200, 50
	for b.Loop() {
		a.clock += glowInterval
		a.View()
	}
}

// The sizes where the arcade changes. Nothing may overlap.
func TestArcadeLayout(t *testing.T) {
	a, _ := newTestApp(t, &fakeEngine{})
	for w := 72; w <= 240; w++ {
		for height := 24; height <= 80; height++ {
			l := a.home.layout(w, height)
			top := 2 // one row of text
			if l.signFont != nil {
				top = l.sign + len(l.signFont['E'])
			}
			if l.play <= top || l.done <= l.play+l.playH-1 || 2*l.doneText < l.done+l.doneH || l.y-1 < 2*l.doneText+2 || l.y+l.size.height >= l.floorEnd || l.floorEnd >= 2*l.footer {
				t.Fatalf("%dx%d: %+v", w, height, l)
			}
			if l.x < 1 || l.x+3*l.step+l.w > w-1 || l.w > l.step-2 || signWidth(l.playFont, "PRESS ENTER") > w-2*marginFor(w)-6 {
				t.Fatalf("%dx%d: %+v", w, height, l)
			}
		}
	}
}

func TestTiers(t *testing.T) {
	a, _ := newTestApp(t, &fakeEngine{})
	send(a, worldMsg{"docker"})
	if a.world.tier().Name != "Building" {
		t.Errorf("the course opens at %s, not at the next mission", a.world.tier().Name)
	}
	a.progress.Finish(a.missions[0])
	inOrder(t, checkFrame(t, a), "1/5", "Next mission  Docker 8")
	a.progress.Finish(a.missions[1])
	inOrder(t, checkFrame(t, a), "2/5", "All missions  You've finished every Building mission")
	send(a, key("enter"))
	if a.screen != a.list || a.list.cursor != 6 {
		t.Errorf("a finished tier opens %T at mission %d", a.screen, a.list.cursor)
	}
}

func TestPassed(t *testing.T) {
	e := &fakeEngine{}
	a, s := newTestApp(t, e)
	startSession(a, a.missions[0])
	finish(a, practice.Finished{Outcome: practice.Passed, StateKnown: true, HideMission: true})
	inOrder(t, checkFrame(t, a), "Level 1", "0 XP, 500 to level 2", "Mission complete. +150 XP", "What broke", "Next mission", "R Replay", "More below")
	last := 0
	for i := 0; a.screen.(*complete).counting(); i++ {
		if a.screen.tick() != countInterval || i > 200 {
			t.Fatal("the XP does not count up")
		}
		a.update(frameMsg{timer: a.timer, after: countInterval})
		if n := a.screen.(*complete).shown(); n < last || n > 150 {
			t.Fatalf("the XP went from %d to %d", last, n)
		} else {
			last = n
		}
	}
	inOrder(t, checkFrame(t, a), "150 XP, 350 to level 2")
	send(a, key("end"))
	if view := checkFrame(t, a); !strings.Contains(view, "Docker only provides DNS") || strings.Contains(view, "More below") {
		t.Errorf("End does not reach the last line:\n%s", view)
	}
	if a.screen.tick() != 0 {
		t.Error("the timer runs while the art is scrolled away")
	}
	if !slices.Equal(e.calls, []string{"remove deckhand-docker-07"}) {
		t.Errorf("calls: %v", e.calls)
	}
	if !s.HideMission {
		t.Error("the hidden mission text was not remembered")
	}

	// Playing it again gives no XP.
	startSession(a, a.missions[0])
	finish(a, practice.Finished{Outcome: practice.Passed, StateKnown: true})
	if view := checkFrame(t, a); strings.Contains(view, "+") || a.progress.XP() != 150 {
		t.Errorf("a finished mission gave XP again:\n%s", view)
	}
	send(a, key("enter"))
	inOrder(t, checkFrame(t, a), "Where did my data go?")
}

func TestLevelUp(t *testing.T) {
	a, s := newTestApp(t, &fakeEngine{})
	s.AnimationOff = true
	a.progress.Missions["podman-01"] = progress.Done{XP: 400}
	startSession(a, a.missions[0])
	finish(a, practice.Finished{Outcome: practice.Passed, StateKnown: true})
	inOrder(t, checkFrame(t, a), "You reached level 2", "550 XP, 450 to level 3", "+150 XP", "Docker 7")
}

func TestOtherOutcomes(t *testing.T) {
	e := &fakeEngine{}
	a, _ := newTestApp(t, e)
	startSession(a, a.missions[0])
	finish(a, practice.Finished{Outcome: practice.Skip, StateKnown: true})
	inOrder(t, checkFrame(t, a), "Where did my data go?", "Start mission")
	if a.progress.XP() != 0 {
		t.Error("skipping gave XP")
	}

	a.progress.Finish(a.missions[0])
	startSession(a, a.missions[1])
	finish(a, practice.Finished{Outcome: practice.Skip, StateKnown: true})
	inOrder(t, checkFrame(t, a), "Basics", "There aren't any missions left")

	startSession(a, a.missions[0])
	finish(a, practice.Finished{Outcome: practice.Quit, StateKnown: true})
	inOrder(t, checkFrame(t, a), "Next mission")

	e.calls = nil
	startSession(a, a.missions[0])
	finish(a, practice.Finished{Outcome: practice.Lost, StateKnown: true})
	inOrder(t, checkFrame(t, a), "The mission terminal closed", "still running", "Go back in", "R Start over")
	if len(e.calls) != 0 {
		t.Errorf("a lost session must keep its container: %v", e.calls)
	}
	if cmd := a.update(reenterMsg{}); cmd == nil {
		t.Error("going back in does nothing")
	}
	a.inShell = false
	send(a, key("esc"))
	if !slices.Equal(e.calls, []string{"remove deckhand-docker-07"}) {
		t.Errorf("leaving must remove the container: %v", e.calls)
	}

	startSession(a, a.missions[0])
	finish(a, practice.Finished{Outcome: practice.Stopped})
	inOrder(t, checkFrame(t, a), "The practice container stopped", "Try again")
}

func TestDockerProblem(t *testing.T) {
	e := &fakeEngine{}
	a, _ := newTestApp(t, e)
	problem := &practice.Problem{Title: "Docker isn't running", Text: "Start Docker."}
	a.check = func(context.Context) error { return problem }
	send(a, startMsg{})
	inOrder(t, checkFrame(t, a), "Docker isn't running", "Start Docker.", "Try again", "Esc Quit")
	a.check = func(context.Context) error { return nil }
	send(a, recheckMsg{})
	inOrder(t, checkFrame(t, a), "Coming soon")
	if !slices.Equal(e.calls, []string{"cleanup"}) {
		t.Errorf("calls: %v", e.calls)
	}
}

func TestNotices(t *testing.T) {
	a, _ := newTestApp(t, &fakeEngine{})
	a.notices = []string{"Your progress file was damaged."}
	send(a, startMsg{})
	inOrder(t, checkFrame(t, a), "Before you continue", "Your progress file was damaged.", "Continue")
	send(a, key("enter"))
	if a.screen != a.home {
		t.Errorf("the notice leads to %T", a.screen)
	}
}

func TestPrepareFailsAndCancel(t *testing.T) {
	e := &fakeEngine{}
	a, _ := newTestApp(t, e)
	startSession(a, a.missions[0])
	session := a.session
	send(a, progressMsg{session, practice.StepReady, ""})
	inOrder(t, checkFrame(t, a), "Docker Mission #7", "0:00", "●  Start the practice container", "●  Wait for", "○  Set up", "Esc Cancel")
	send(a, preparedMsg{session, errors.New("boom")})
	inOrder(t, checkFrame(t, a), "Something went wrong", "boom", "Try again")

	startSession(a, a.missions[0])
	session = a.session
	send(a, key("esc"))
	inOrder(t, checkFrame(t, a), "What's broken")
	send(a, preparedMsg{session, context.Canceled})
	inOrder(t, checkFrame(t, a), "What's broken")
}

// everyScreen opens each screen.
func everyScreen(a *App) map[string]func() {
	m := a.missions[0]
	return map[string]func(){
		"home":      func() { send(a, homeMsg{}) },
		"list":      func() { send(a, listMsg{track: "docker"}) },
		"last":      func() { send(a, listMsg{track: "docker"}); send(a, key("end")) },
		"world":     func() { send(a, worldMsg{"docker"}) },
		"briefing":  func() { send(a, briefingMsg{m}) },
		"preparing": func() { startSession(a, m) },
		"complete":  func() { a.show(newComplete(a, m, a.missions[1], 0, "")) },
		"lost":      func() { a.show(newLost(a, m, "")) },
	}
}

func TestSizes(t *testing.T) {
	t.Cleanup(func() { setTheme(colorprofile.TrueColor) })
	for _, p := range []colorprofile.Profile{colorprofile.TrueColor, colorprofile.ANSI, colorprofile.ASCII} {
		setTheme(p)
		for _, size := range [][2]int{{1, 1}, {10, 3}, {30, 8}, {40, 10}, {60, 16}, {73, 24}, {80, 24}, {80, 60}, {100, 30}, {128, 40}, {140, 40}, {200, 50}, {400, 100}} {
			a, _ := newTestApp(t, &fakeEngine{})
			for name, open := range everyScreen(a) {
				open()
				send(a, tea.WindowSizeMsg{Width: size[0], Height: size[1]})
				view := checkFrame(t, a)
				if t.Failed() {
					t.Fatalf("%s at %v with %v:\n%s", name, size, p, view)
				}
				if size[0] >= 40 && size[1] >= 10 && !strings.Contains(view, "Esc ") {
					t.Errorf("%s at %v does not show how to leave:\n%s", name, size, view)
				}
				if name == "last" && size[1] >= 8 && size[0] >= 40 && !strings.Contains(view, "Everything") {
					t.Errorf("the selected mission is not visible at %v:\n%s", size, view)
				}
			}
		}
	}
}

func TestAnimation(t *testing.T) {
	a, s := newTestApp(t, &fakeEngine{})
	if a.animate() == nil {
		t.Fatal("Home does not move")
	}
	if a.animate() != nil {
		t.Error("a second timer started")
	}
	before := a.View().Content
	for range 8 {
		a.update(frameMsg{timer: a.timer, after: scene.Interval})
	}
	if a.View().Content == before {
		t.Error("the whale does not move")
	}
	a.update(frameMsg{timer: a.timer - 1, after: time.Hour})
	if a.clock != 8*scene.Interval {
		t.Error("an old timer moved the clock")
	}
	a.inShell = true
	if a.animate() != nil {
		t.Error("the timer runs while the shell has the terminal")
	}
	a.inShell = false
	send(a, listMsg{track: "docker"})
	if a.animate() != nil {
		t.Error("the timer runs on the list, which has no art")
	}
	for _, open := range []tea.Msg{homeMsg{}, worldMsg{"docker"}} {
		send(a, open)
		if a.waiting = 0; a.animate() == nil {
			t.Errorf("%T does not move", open)
		}
	}
	a.waiting = 0

	send(a, key("a"))
	if a.animate() != nil {
		t.Error("the timer runs with animation off")
	}
	inOrder(t, checkFrame(t, a), "A Animation on")
	if saved, err := settings.Load(s.Path()); err != nil || !saved.AnimationOff {
		t.Errorf("the choice was not saved: %+v, %v", saved, err)
	}
}

func TestCommandKeepsLines(t *testing.T) {
	in := "cat > a.rb <<'END'\nfile '/tmp/x' do\n  content  'two  spaces'\n\n  mode '0644'\nend\nEND"
	if got := ansi.Strip(command(in, 60)); got != in {
		t.Errorf("got:\n%s\nwant:\n%s", got, in)
	}
}

func quitting(a *App) bool {
	_, ok := a.first.(tea.QuitMsg)
	return ok
}

func TestEscGoesBack(t *testing.T) {
	problem := &practice.Problem{Title: "Docker isn't running", Text: "Start Docker."}
	tests := []struct {
		name   string
		open   func(a *App)
		label  string
		quits  bool
		remove bool
	}{
		{"tools", func(a *App) {}, "Esc Quit", true, false},
		{"course", func(a *App) { send(a, worldMsg{"docker"}) }, "Esc Tools", false, false},
		{"list", func(a *App) { send(a, listMsg{track: "docker"}) }, "Esc Docker", false, false},
		{"briefing", func(a *App) { send(a, briefingMsg{a.missions[0]}) }, "Esc Back", false, false},
		{"complete", func(a *App) { a.show(newComplete(a, a.missions[0], a.missions[1], 0, "")) }, "Esc Docker", false, false},
		{"last complete", func(a *App) { a.show(newComplete(a, a.missions[1], nil, 0, "")) }, "Esc Docker", false, false},
		{"lost session", func(a *App) {
			startSession(a, a.missions[0])
			finish(a, practice.Finished{Outcome: practice.Lost})
		}, "Esc Docker", false, true},
		{"no Docker at the start", func(a *App) { send(a, checkedMsg{problem}) }, "Esc Quit", true, false},
		{"no Docker after opening a briefing", func(a *App) {
			send(a, briefingMsg{a.missions[0]})
			send(a, checkedMsg{problem})
		}, "Esc Tools", false, false},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			e := &fakeEngine{}
			a, _ := newTestApp(t, e)
			tt.open(a)
			if view := checkFrame(t, a); !strings.Contains(view, tt.label) {
				t.Errorf("the key line does not show %q:\n%s", tt.label, view)
			}
			send(a, key("esc"))
			if quitting(a) != tt.quits {
				t.Errorf("quits: %v, want %v", quitting(a), tt.quits)
			}
			if !tt.quits {
				if tt.label != "Esc Tools" {
					if a.screen != a.world {
						t.Errorf("Esc leads to %T, want the course", a.screen)
					}
					send(a, key("esc"))
				}
				if a.screen != a.home {
					t.Errorf("Esc leads to %T, want the tools", a.screen)
				}
				if send(a, key("esc")); !quitting(a) {
					t.Error("another Esc does not quit")
				}
			}
			if removed := slices.Contains(e.calls, "remove deckhand-docker-07"); removed != tt.remove {
				t.Errorf("container removed: %v, want %v", removed, tt.remove)
			}
		})
	}
}

// buffer collects what the app and the shell write.
type buffer struct {
	mu sync.Mutex
	b  bytes.Buffer
}

func (b *buffer) Write(p []byte) (int, error) {
	b.mu.Lock()
	defer b.mu.Unlock()
	return b.b.Write(p)
}

const leftOn = "\x1b[?1004h"

// TestHelperShell stands in for a mission shell that ends without cleaning up.
func TestHelperShell(t *testing.T) {
	if os.Getenv("DECKHAND_HELPER_SHELL") == "" {
		t.Skip("only used by TestTerminalIsCleanAfterShell")
	}
	os.Stdout.WriteString(leftOn)
	os.Exit(1)
}

func TestTerminalIsCleanAfterShell(t *testing.T) {
	a, _ := newTestApp(t, &fakeEngine{})
	a.first = playMsg{a.missions[0]}
	out := &buffer{}
	a.shell = func(string) *exec.Cmd {
		cmd := exec.Command(os.Args[0], "-test.run=^TestHelperShell$")
		cmd.Env = append(os.Environ(), "DECKHAND_HELPER_SHELL=1")
		cmd.Stdout = out
		return cmd
	}
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()
	p := tea.NewProgram(a, tea.WithContext(ctx), tea.WithInput(nil), tea.WithOutput(out), tea.WithoutSignals())
	a.finish = func(context.Context, string) practice.Finished {
		go p.Quit()
		return practice.Finished{Outcome: practice.Lost}
	}
	if _, err := p.Run(); err != nil {
		t.Fatal(err)
	}
	text := out.b.String()
	i := strings.LastIndex(text, leftOn)
	if i < 0 {
		t.Fatal("the shell did not run")
	}
	after := text[i+len(leftOn):]
	for _, mode := range []string{"1004"} {
		if !strings.Contains(after, "\x1b[?"+mode+"l") || strings.Contains(after, "\x1b[?"+mode+"h") {
			t.Errorf("mode %s is still on after the shell", mode)
		}
	}
}

func TestLaunch(t *testing.T) {
	a, _ := newTestApp(t, &fakeEngine{})
	m := a.missions[0]
	send(a, briefingMsg{m})
	inOrder(t, checkFrame(t, a), "What's broken", "Start mission", "Enter")
	a.show(newPreparing(a, m))
	p := a.screen.(*preparing)
	for _, size := range [][2]int{{1, 1}, {30, 8}, {80, 24}, {128, 40}, {200, 50}} {
		send(a, tea.WindowSizeMsg{Width: size[0], Height: size[1]})
		for at := time.Duration(0); at < launchTime-100*time.Millisecond; at += launchInterval {
			p.started = time.Now().Add(-at)
			view := checkFrame(t, a)
			if size[0] >= 80 {
				inOrder(t, view, "What's broken", "Here we go!")
			}
		}
	}
	p.started = time.Now().Add(-launchTime)
	inOrder(t, checkFrame(t, a), "Start the practice container", "Esc Cancel")

	a.settings.AnimationOff = true
	send(a, briefingMsg{m})
	a.show(newPreparing(a, m))
	inOrder(t, checkFrame(t, a), "Start the practice container")
}

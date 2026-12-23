// Package ui is the Bubble Tea app: the screens outside the mission terminal
// and the way from one to the next.
package ui

import (
	"context"
	"errors"
	"fmt"
	"os/exec"
	"strings"
	"time"

	tea "charm.land/bubbletea/v2"
	"github.com/atotto/clipboard"

	"deckhand/internal/mission"
	"deckhand/internal/practice"
	"deckhand/internal/progress"
	"deckhand/internal/settings"
)

// Engine is what the app needs from practice.Engine.
type Engine interface {
	CleanUp(ctx context.Context) error
	Prepare(ctx context.Context, s practice.Spec, report func(practice.Step, string)) error
	Remove(container string) error
}

// Navigation messages. Screens send them, and App.Update acts on them.
type (
	homeMsg  struct{}               // show the tools
	worldMsg struct{ track string } // show the main screen of a course
	listMsg  struct {               // show the missions of a track
		track  string
		number int // the mission to select, or 0 for the next one
	}
	briefingMsg  struct{ m *mission.Mission } // show a briefing
	playMsg      struct{ m *mission.Mission } // start a mission from the beginning
	reenterMsg   struct{}                     // open the terminal of the current mission again
	leaveMsg     struct{ to tea.Msg }         // give up the current mission and go to another screen
	animationMsg struct{}                     // turn animation on or off
	startMsg     struct{}                     // show the notices, then the first screen
	recheckMsg   struct{}                     // look for Docker again
)

// Results of work in the background. session tells old results from new ones.
type (
	checkedMsg  struct{ err error }
	progressMsg struct {
		session int
		step    practice.Step
		line    string
	}
	preparedMsg struct {
		session int
		err     error
	}
	shellClosedMsg struct {
		session int
		err     error
		after   time.Duration
	}
	finishedMsg struct {
		session int
		result  practice.Finished
		reason  string
	}
	removedMsg struct{ err error }
	frameMsg   struct {
		timer int
		after time.Duration
	}
)

// App is the root model.
type App struct {
	engine   Engine
	settings *settings.Settings
	progress *progress.Progress
	missions []*mission.Mission
	notices  []string // problems to show before the next screen

	// Replaced in tests.
	check     func(context.Context) error
	shell     func(container string) *exec.Cmd
	finish    func(context.Context, string) practice.Finished
	clipboard func(string) error

	home          *home
	world         *world
	list          *list
	screen        screen
	first         tea.Msg
	width, height int

	// Animation. clock only runs while something on the screen moves.
	clock   time.Duration
	timer   int           // the number of the current timer
	waiting time.Duration // how long it runs, or 0 when there is none
	inShell bool          // the mission shell has the terminal

	// The current mission.
	session int
	spec    practice.Spec
	cancel  context.CancelFunc
	updates chan progressMsg
	removed chan struct{} // closed when the previous container is gone
}

// Config is what the app works with.
type Config struct {
	Engine   Engine
	Settings *settings.Settings
	Progress *progress.Progress
	Missions []*mission.Mission
	Start    *mission.Mission // opens this mission instead of Home
	Notices  []string         // problems the player must know about
}

// New returns the app.
func New(c Config) *App {
	a := &App{
		engine: c.Engine, settings: c.Settings, progress: c.Progress, missions: c.Missions, notices: c.Notices,
		check: practice.Check, shell: practice.Shell, finish: practice.Finish,
		clipboard: clipboard.WriteAll,
		first:     recheckMsg{}, width: 80, height: 24,
	}
	a.home, a.list = &home{app: a}, &list{app: a}
	a.world = &world{app: a, track: mission.Tracks[0]}
	a.home.choose()
	a.screen = a.home
	if c.Start != nil {
		a.first = playMsg{c.Start}
	}
	return a
}

// Stop cancels a preparation that is still running. Call it after the program
// ends and before closing the engine.
func (a *App) Stop() {
	if a.cancel != nil {
		a.cancel()
	}
}

// Init implements tea.Model.
func (a *App) Init() tea.Cmd {
	return func() tea.Msg { return startMsg{} }
}

// View implements tea.Model.
func (a *App) View() tea.View {
	c := newCanvas(max(a.width, 1), max(a.height, 1))
	a.screen.draw(c)
	v := tea.NewView(c.Render())
	v.AltScreen = true
	v.WindowTitle = "Deckhand"
	return v
}

func (a *App) show(s screen) { a.screen = s }

// showNotices shows the problems the player has not seen yet, if there are
// any. Every key on that screen continues with then.
func (a *App) showNotices(then tea.Msg) bool {
	if len(a.notices) == 0 {
		return false
	}
	text := strings.Join(a.notices, "\n\n")
	a.notices = nil
	a.show(newMessage(a, "Before you continue", text, "", action{label: "Continue", msg: then}, action{"esc", "Esc", "Continue", then}))
	return true
}

func (a *App) showHome() {
	if !a.showNotices(homeMsg{}) {
		a.home.choose()
		a.show(a.home)
	}
}

// Update implements tea.Model.
func (a *App) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	return a, tea.Batch(a.update(msg), a.animate())
}

// animate starts a timer for the next frame if something moves. A timer that
// takes longer than the screen now needs is replaced.
func (a *App) animate() tea.Cmd {
	if a.inShell {
		return nil
	}
	d := a.screen.tick()
	if d == 0 || (a.waiting > 0 && a.waiting <= d) {
		return nil
	}
	a.timer++
	a.waiting = d
	timer := a.timer
	return tea.Tick(d, func(time.Time) tea.Msg { return frameMsg{timer, d} })
}

func (a *App) update(msg tea.Msg) tea.Cmd {
	switch msg := msg.(type) {
	case tea.WindowSizeMsg:
		a.width, a.height = msg.Width, msg.Height
		return nil
	case tea.KeyPressMsg:
		if msg.String() == "ctrl+c" {
			return tea.Quit
		}
	case tea.ColorProfileMsg:
		setTheme(msg.Profile)
		return nil
	case frameMsg:
		if msg.timer != a.timer {
			return nil
		}
		a.waiting = 0
		if a.inShell || a.screen.tick() == 0 {
			return nil
		}
		if !a.settings.AnimationOff {
			a.clock += msg.after
		}

	case startMsg:
		if a.showNotices(startMsg{}) {
			return nil
		}
		return func() tea.Msg { return a.first }
	case animationMsg:
		a.settings.AnimationOff = !a.settings.AnimationOff
		// If this fails, the choice still counts until Deckhand closes.
		_ = a.settings.Save()
		return nil
	case homeMsg:
		a.showHome()
		return nil
	case worldMsg:
		if !a.showNotices(msg) {
			a.world.open(msg.track)
			a.show(a.world)
		}
		return nil
	case listMsg:
		a.list.open(msg.track, msg.number)
		a.show(a.list)
		return nil
	case briefingMsg:
		var back tea.Msg = worldMsg{msg.m.Track}
		if a.screen == a.list {
			back = listMsg{msg.m.Track, msg.m.Number}
		}
		a.show(newBriefing(a, msg.m, back))
		return nil
	case recheckMsg:
		a.showHome()
		return func() tea.Msg {
			if err := a.check(context.Background()); err != nil {
				return checkedMsg{err}
			}
			return removedMsg{a.engine.CleanUp(context.Background())}
		}
	case checkedMsg:
		// Starting a mission checks Docker again and shows its own message.
		if a.cancel != nil {
			return nil
		}
		// The check can end after the player opened another screen. Only Home
		// has no screen before it.
		back := action{"esc", "Esc", "Tools", homeMsg{}}
		if a.screen == a.home {
			back = action{"esc", "Esc", "Quit", tea.QuitMsg{}}
		}
		a.show(newProblem(a, asProblem(msg.err), recheckMsg{}, back))
		return nil
	case removedMsg:
		if msg.err != nil {
			a.notices = append(a.notices, "Deckhand couldn't remove an old practice container. It'll try again next time you start it. Here's the error: "+msg.err.Error())
		}
		return nil

	case playMsg:
		return a.play(msg.m)
	case progressMsg:
		if msg.session != a.session {
			return nil
		}
		return tea.Batch(a.screen.update(msg), a.nextProgress())
	case preparedMsg:
		if msg.session != a.session {
			return nil
		}
		if msg.err != nil {
			end := a.endSession()
			a.show(newProblem(a, asProblem(msg.err), playMsg{a.spec.Mission}, action{"esc", "Esc", "Back", briefingMsg{a.spec.Mission}}))
			return end
		}
		if p, ok := a.screen.(*preparing); ok {
			p.done = true
		}
		return a.openShell()
	case reenterMsg:
		return a.openShell()
	case shellClosedMsg:
		if msg.session != a.session {
			return nil
		}
		a.inShell = false
		container := a.spec.Container
		return tea.Sequence(tea.Raw(resetTerminal), func() tea.Msg {
			reason := ""
			if msg.err != nil && msg.after < 3*time.Second {
				reason = fmt.Sprintf("The terminal closed as soon as it opened. Here's the error from `docker exec`: %v.", msg.err)
			}
			return finishedMsg{msg.session, a.finish(context.Background(), container), reason}
		})
	case finishedMsg:
		if msg.session != a.session {
			return nil
		}
		return a.finished(msg.result, msg.reason)
	case leaveMsg:
		return tea.Batch(a.endSession(), a.update(msg.to))
	}
	return a.screen.update(msg)
}

// play prepares the container for m and then opens its terminal.
func (a *App) play(m *mission.Mission) tea.Cmd {
	end := a.endSession()
	ctx, cancel := context.WithCancel(context.Background())
	a.cancel = cancel
	a.spec = practice.SpecFor(m, a.settings.HideMission)
	progress := make(chan progressMsg)
	a.updates = progress
	session, spec, removed := a.session, a.spec, a.removed

	prepare := func() tea.Msg {
		defer close(progress)
		// The old container can have the same name, and its removal must not
		// hit the new one.
		if removed != nil {
			select {
			case <-removed:
			case <-ctx.Done():
				return preparedMsg{session, ctx.Err()}
			}
		}
		if err := a.check(ctx); err != nil {
			return preparedMsg{session, err}
		}
		// A leftover that cannot be removed only matters if it is in the way,
		// and then Prepare reports it.
		_ = a.engine.CleanUp(ctx)
		err := a.engine.Prepare(ctx, spec, func(step practice.Step, line string) {
			select {
			case progress <- progressMsg{session, step, line}:
			case <-ctx.Done():
			}
		})
		return preparedMsg{session, err}
	}
	a.show(newPreparing(a, m))
	return tea.Batch(end, a.nextProgress(), prepare)
}

func (a *App) nextProgress() tea.Cmd {
	progress := a.updates
	return func() tea.Msg {
		if p, ok := <-progress; ok {
			return p
		}
		return nil
	}
}

// resetTerminal turns off what tmux can leave on when the connection to the
// container breaks. Without it, switching windows would print stray
// characters after Deckhand closes. Bubble Tea sets the modes it uses itself, so they are not
// here. This must be sent after Bubble Tea has the terminal back, because only
// then do older Windows consoles read escape codes instead of printing them.
const resetTerminal = "\x1b[?1004l" + // focus reports
	"\x1b[?1l\x1b>" + // normal cursor keys and keypad
	"\x1b7\x1b[r\x1b8" + // scroll the whole screen, and keep the cursor where it is
	"\x0f\x1b(B\x1b[m" + // normal characters and colours
	"\x1b[0 q" // the player's own cursor shape

// openShell hands the terminal to the practice container.
func (a *App) openShell() tea.Cmd {
	session, start := a.session, time.Now()
	a.inShell = true
	return tea.ExecProcess(a.shell(a.spec.Container), func(err error) tea.Msg {
		return shellClosedMsg{session, err, time.Since(start)}
	})
}

// finished decides what follows the mission terminal.
func (a *App) finished(f practice.Finished, reason string) tea.Cmd {
	m := a.spec.Mission
	if f.StateKnown && f.HideMission != a.settings.HideMission {
		a.settings.HideMission = f.HideMission
		// If this fails, the choice still counts until Deckhand closes.
		_ = a.settings.Save()
	}
	if f.Outcome == practice.Lost {
		a.show(newLost(a, m, reason))
		return nil
	}
	end := a.endSession()
	switch f.Outcome {
	case practice.Passed:
		problem := ""
		gained, err := a.progress.Finish(m)
		if err != nil {
			problem = "Deckhand couldn't save your progress. You'll lose it when you close Deckhand. Here's the error: " + err.Error()
		}
		a.show(newComplete(a, m, a.progress.Next(a.missions, "", m), gained, problem))
	case practice.Skip:
		if next := a.progress.Next(a.missions, "", m); next != nil {
			a.show(newBriefing(a, next, worldMsg{next.Track}))
		} else {
			a.list.open(m.Track, m.Number)
			a.list.notice = "There aren't any missions left"
			a.show(a.list)
		}
	case practice.Quit:
		return tea.Batch(end, a.update(worldMsg{m.Track}))
	default:
		a.show(newProblem(a, &practice.Problem{
			Title: "The practice container stopped",
			Text:  "Your work in this mission is gone because the container stopped. You can start the mission over.",
		}, playMsg{m}, courseKey(m)))
	}
	return end
}

// endSession forgets the current mission, stops its preparation and returns a
// command that removes its container.
func (a *App) endSession() tea.Cmd {
	a.session++
	if a.cancel == nil {
		return nil
	}
	a.cancel()
	a.cancel = nil
	container, removed := a.spec.Container, make(chan struct{})
	a.removed = removed
	return func() tea.Msg {
		defer close(removed)
		return removedMsg{a.engine.Remove(container)}
	}
}

// courseKey goes back to the course of a mission.
func courseKey(m *mission.Mission) action {
	return action{"esc", "Esc", mission.TrackName(m.Track), worldMsg{m.Track}}
}

func asProblem(err error) *practice.Problem {
	var p *practice.Problem
	if errors.As(err, &p) {
		return p
	}
	return &practice.Problem{Title: "Something went wrong", Text: "Here's the error:", Output: err.Error()}
}

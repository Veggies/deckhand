package ui

import (
	"fmt"
	"math"
	"strings"
	"time"

	tea "charm.land/bubbletea/v2"
	"github.com/charmbracelet/harmonica"
	"github.com/charmbracelet/x/ansi"

	"deckhand/internal/mission"
	"deckhand/internal/practice"
	"deckhand/internal/progress"
	"deckhand/internal/scene"
)

const (
	columnGap   = 4
	columnsFrom = 96 // the text width that has room for three columns
	readable    = 100
	unwrapped   = 1 << 16 // the width of text for the clipboard, which has no columns
)

// newBriefing shows what is broken. back is the screen before it.
func newBriefing(a *App, m *mission.Mission, back tea.Msg) *doc {
	return &doc{
		app:  a,
		kind: scene.Night,
		name: mission.TrackName(m.Track),
		layout: func(w, rows int) (int, string) {
			text := titleLine(w, plain(m.Title()), th.ink, "") + "\n\n" + briefingText(m, w)
			return artRows(a.width, rows-2-strings.Count(text, "\n")), text
		},
		copy:   func() string { return copied(m.Title(), briefingText(m, unwrapped)) },
		corner: func() (string, string) { return missionCorner(m) },
		bar:    action{label: "Start mission", msg: playMsg{m}},
		keys:   []action{{"esc", "Esc", "Back", back}},
		starts: true,
	}
}

func missionCorner(m *mission.Mission) (string, string) {
	return fmt.Sprintf("%s %d of %d", mission.TrackName(m.Track), m.Number, mission.Size(m.Track)), fmt.Sprintf("%d XP", m.XP)
}

// copied is the text of a screen for the clipboard.
func copied(title, text string) string {
	return strings.TrimSpace(plain(title)+"\n\n"+ansi.Strip(text)) + "\n"
}

func section(heading, body string) string { return headingStyle.Render(heading) + "\n" + body }

func briefingText(m *mission.Mission, w int) string {
	broken := func(w int) string { return section("What's broken", prose(m.Briefing, w)) }
	goals := func(w int) string { return section("Goals", bullets(m.Goals, w)) }
	if w < columnsFrom || w == unwrapped {
		return broken(w) + "\n\n" + goals(w)
	}
	first := (w - columnGap) * 58 / 100
	second := w - columnGap - first
	return columns([]int{first, second}, broken(first), goals(second))
}

// complete is the screen after passing a mission. The XP counts up.
type complete struct {
	*doc
	from, final int
	xp, speed   float64
	spring      harmonica.Spring
}

const countInterval = time.Second / 30

func newComplete(a *App, m, next *mission.Mission, gained int, problem string) *complete {
	final := a.progress.XP()
	p := &complete{from: final - gained, final: final, xp: float64(final - gained), spring: harmonica.NewSpring(harmonica.FPS(30), 5, 1)}
	if a.settings.AnimationOff {
		p.xp = float64(final)
	}
	p.doc = &doc{
		app:  a,
		kind: scene.Sunrise,
		name: mission.TrackName(m.Track),
		layout: func(w, rows int) (int, string) {
			art := artRows(a.width, rows-10)
			title := "Mission complete."
			if gained > 0 {
				title += fmt.Sprintf(" +%d XP", gained)
			}
			right := plain(m.ShortTitle())
			if art == 0 {
				right = fmt.Sprintf("%s, %d XP", p.level(), p.shown())
			}
			text := titleLine(w, title, th.ink, right) + "\n\n"
			if problem != "" {
				text += wrap(fg(th.coral).Render(problem), w) + "\n\n"
			}
			return art, text + debriefText(m, w)
		},
		corner: func() (string, string) {
			level, left := progress.Level(p.shown())
			return p.level(), fmt.Sprintf("%d XP, %d to level %d", p.shown(), left, level+1)
		},
		bar: action{label: "All missions", help: "You've finished every mission so far.", msg: listMsg{track: m.Track}},
		keys: []action{
			{"r", "R", "Replay", playMsg{m}},
			courseKey(m),
		},
		copy: func() string { return copied(m.Title(), debriefText(m, unwrapped)) },
		moving: func() time.Duration {
			if p.counting() {
				return countInterval
			}
			return 0
		},
	}
	if next != nil {
		p.bar = action{label: "Next mission", help: plain(next.ShortTitle()), msg: briefingMsg{next}}
	}
	return p
}

// level names the level, and says so when it is new.
func (p *complete) level() string {
	level, _ := progress.Level(p.shown())
	if old, _ := progress.Level(p.from); level > old {
		return fmt.Sprintf("You reached level %d", level)
	}
	return fmt.Sprintf("Level %d", level)
}

func (p *complete) shown() int     { return int(math.Round(p.xp)) }
func (p *complete) counting() bool { return p.xp != float64(p.final) }

func (p *complete) update(msg tea.Msg) tea.Cmd {
	if _, ok := msg.(frameMsg); ok && p.counting() {
		p.xp, p.speed = p.spring.Update(p.xp, p.speed, float64(p.final))
		if math.Abs(float64(p.final)-p.xp) < 0.5 {
			p.xp = float64(p.final)
		}
	}
	return p.doc.update(msg)
}

// debriefText has the three columns of the mockup, then the fix and the
// answer. Narrow windows keep the order of the lesson template. A mission
// without Seen has two columns.
func debriefText(m *mission.Mission, w int) string {
	d := m.Debrief
	broke := func(w int) string { return section("What broke", prose(d.Issue, w)) }
	seen := func(w int) string { return section("Where it happens", prose(d.Seen, w)) }
	question := func(w int) string { return section("Interview question", prose(d.Question, w)) }
	wide := min(w, readable)
	if w == unwrapped {
		wide = w
	}
	fix := section("The fix", fixText(m, wide))
	answer := section("Answer", prose(d.Answer, wide))
	// Not in the briefing, because it gives away the fix.
	practiced := section("You practiced", bullets(m.Practise, wide))
	if w < columnsFrom || w == unwrapped {
		parts := []string{broke(w), fix}
		if d.Seen != "" {
			parts = append(parts, seen(w))
		}
		return strings.Join(append(parts, question(w), answer, practiced), "\n\n")
	}
	if d.Seen == "" {
		half := (w - columnGap) / 2
		return strings.Join([]string{
			columns([]int{half, half}, broke(half), question(half)), fix, answer, practiced,
		}, "\n\n")
	}
	third := (w - 2*columnGap) / 3
	return strings.Join([]string{
		columns([]int{third, third, third}, broke(third), seen(third), question(third)), fix, answer, practiced,
	}, "\n\n")
}

// newLost is for a terminal that closed without a result while the container
// still runs.
func newLost(a *App, m *mission.Mission, reason string) *doc {
	text := "Your practice container is still running. Go back in and you'll pick up where you left off."
	if reason != "" {
		text = reason + "\n\n" + text
	}
	return newMessage(a, "The mission terminal closed", text, "",
		action{label: "Go back in", help: plain(m.ShortTitle()), msg: reenterMsg{}},
		action{"r", "R", "Start over", playMsg{m}},
		action{"esc", "Esc", mission.TrackName(m.Track), leaveMsg{worldMsg{m.Track}}})
}

func newProblem(a *App, p *practice.Problem, retry tea.Msg, back action) *doc {
	return newMessage(a, p.Title, p.Text, p.Output, action{label: "Try again", msg: retry}, back)
}

func newMessage(a *App, title, text, output string, bar action, keys ...action) *doc {
	copy := func() string { return copied(title, prose(text, unwrapped)+"\n\n"+output) }
	return &doc{app: a, bar: bar, keys: keys, copy: copy, layout: func(w, _ int) (int, string) {
		w = min(w, readable)
		s := titleLine(w, title, th.coral, "") + "\n\n" + prose(text, w)
		if output != "" {
			s += "\n\n" + mutedStyle.Render(wrap(output, w))
		}
		return 0, s
	}}
}

// preparing shows the progress while the practice container starts.
type preparing struct {
	app     *App
	m       *mission.Mission
	step    practice.Step
	done    bool
	output  []string
	started time.Time
	from    *doc // the briefing, which shows the launch first
}

var stepNames = [practice.StepCount]string{
	practice.StepImage: "Get the practice image",
	practice.StepStart: "Start the practice container",
	practice.StepReady: "Wait for the container",
	practice.StepSetup: "Set up the mission",
}

func newPreparing(a *App, m *mission.Mission) *preparing {
	p := &preparing{app: a, m: m, started: time.Now()}
	if d, ok := a.screen.(*doc); ok && d.starts && !a.settings.AnimationOff {
		p.from = d
	}
	return p
}

func (p *preparing) keys() []action {
	return []action{{"esc", "Esc", "Cancel", leaveMsg{briefingMsg{p.m}}}}
}

func (p *preparing) update(msg tea.Msg) tea.Cmd {
	switch msg := msg.(type) {
	case tea.KeyPressMsg:
		return pressed(p.keys(), msg.String())
	case progressMsg:
		if msg.step != p.step {
			p.step, p.output = msg.step, nil
		}
		if msg.line != "" {
			if n := len(p.output); n > 0 && strings.HasPrefix(msg.line, practice.Downloading) && strings.HasPrefix(p.output[n-1], practice.Downloading) {
				p.output = p.output[:n-1]
			}
			p.output = append(p.output, msg.line)
			p.output = p.output[max(0, len(p.output)-50):]
		}
	}
	return nil
}

// launching reports whether the briefing is still on the screen.
func (p *preparing) launching() bool { return p.from != nil && time.Since(p.started) < launchTime }

func (p *preparing) draw(c *canvas) {
	if p.launching() {
		p.from.launch(c, time.Since(p.started))
		return
	}
	m := marginFor(c.w)
	w := c.w - 2*m
	art := artRows(c.w, c.h-12)
	accent, line := missionCorner(p.m)
	p.app.art(c, 0, art, scene.Night, mission.TrackName(p.m.Track), accent, line)
	y := art + 1
	if c.h < 12 {
		y = 0
	}
	seconds := int(time.Since(p.started).Seconds())
	c.text(m, y, titleLine(w, plain(p.m.Title()), th.ink, fmt.Sprintf("%d:%02d", seconds/60, seconds%60)))
	p.segments(c, m, y+2, w)
	y += 4
	for i, name := range stepNames {
		step := practice.Step(i)
		switch {
		case p.done || step < p.step:
			c.text(m, y, fg(th.teal).Render("●")+"  "+mutedStyle.Render(name))
		case step == p.step:
			c.text(m, y, fg(th.amber).Render("●")+"  "+boldStyle.Render(name))
		default:
			c.text(m, y, fg(th.ring).Render("○")+"  "+fg(th.faint).Render(name))
		}
		y++
	}
	footer := c.h - 1
	if c.h >= 30 {
		footer--
	}
	if room := footer - y - 2; len(p.output) > 0 && room > 0 {
		c.text(m, y+1, output(strings.Join(p.output[max(0, len(p.output)-room):], "\n"), w))
	}
	c.fill(0, footer, c.w, 1, th.bg)
	c.footer(m, footer, p.keys(), "")
}

// segments draws a bar with one part for each step. The part of the current
// step has a light that moves, because docker does not say how long it takes.
func (p *preparing) segments(c *canvas, x, y, w int) {
	n := len(stepNames)
	size := max((w-(n-1))/n, 0)
	light := min(6, size)
	for i := range n {
		col, step := th.ring, practice.Step(i)
		if p.done || step < p.step {
			col = th.teal
		}
		c.text(x, y, fg(col).Render(strings.Repeat("▄", size)))
		if step == p.step && !p.done {
			at, way := 0, size-light
			if way > 0 {
				at = int(p.app.clock/scene.Interval) % (2 * way)
				at = min(at, 2*way-at)
			}
			c.text(x+at, y, fg(th.amber).Render(strings.Repeat("▄", light)))
		}
		x += size + 1
	}
}

func (p *preparing) tick() time.Duration {
	if p.launching() {
		return launchInterval
	}
	if p.app.settings.AnimationOff {
		return time.Second // for the clock
	}
	return scene.Interval
}

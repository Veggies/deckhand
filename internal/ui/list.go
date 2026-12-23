package ui

import (
	"fmt"
	"time"

	tea "charm.land/bubbletea/v2"
	"github.com/charmbracelet/x/ansi"

	"deckhand/internal/mission"
	"deckhand/internal/progress"
)

// list is the mission list of a course.
type list struct {
	app    *App
	track  string
	cursor int // mission number
	offset int
	notice string // replaces the number of missions that are ready
}

// open shows a track and selects a mission, or the next one if number is 0.
func (l *list) open(track string, number int) {
	l.track = track
	l.cursor, l.offset, l.notice = max(number, 1), 0, ""
	if m := l.app.progress.Next(l.app.missions, track, nil); m != nil && m.Track == track && number == 0 {
		l.cursor = m.Number
	}
}

func (l *list) mission(number int) *mission.Mission {
	for _, m := range l.app.missions {
		if m.Track == l.track && m.Number == number {
			return m
		}
	}
	return nil
}

func (l *list) size() int { return mission.Size(l.track) }

func (l *list) keys() []action {
	keys := []action{{label: "↑↓", help: "Choose mission"}}
	if m := l.mission(l.cursor); m != nil {
		keys = append(keys, action{"enter", "Enter", "Open", briefingMsg{m}})
	}
	return append(keys, action{"esc", "Esc", mission.TrackName(l.track), worldMsg{l.track}})
}

func (l *list) update(msg tea.Msg) tea.Cmd {
	switch msg := msg.(type) {
	case tea.KeyPressMsg:
		switch msg.String() {
		case "up", "k":
			l.cursor = max(l.cursor-1, 1)
		case "down", "j":
			l.cursor = min(l.cursor+1, l.size())
		case "home", "g":
			l.cursor = 1
		case "end", "G":
			l.cursor = l.size()
		default:
			return pressed(l.keys(), msg.String())
		}
	}
	return nil
}

func (l *list) tick() time.Duration { return 0 }

func (l *list) draw(c *canvas) {
	m, footer := marginFor(c.w), c.h-1
	if c.h >= 36 {
		footer--
	}
	top := l.header(c, m)
	info := l.notice
	end := l.tiers(c, m, top, footer-1)
	ready := 0
	for n := 1; n <= l.size(); n++ {
		if l.mission(n) != nil {
			ready++
		}
	}
	if info == "" && ready < l.size() {
		info = fmt.Sprintf("%d of %d ready, %d coming", ready, l.size(), l.size()-ready)
	}
	c.fill(0, footer, c.w, 1, th.bg)
	if !c.footer(m, footer, l.keys(), mutedStyle.Render(info)) && end <= footer-2 {
		c.text(m, footer-2, mutedStyle.Render(info))
	}
}

// header draws the course and the level, and returns the first row below it.
func (l *list) header(c *canvas, m int) int {
	rows, y := 3, 1
	if c.h < 30 {
		rows, y = 1, 0
	}
	c.fill(0, 0, c.w, rows, th.panel)
	xp := l.app.progress.XP()
	level, _ := progress.Level(xp)
	status := fmt.Sprintf("Level %d, %d XP", level, xp)
	name := mission.TrackName(l.track)
	count := fmt.Sprintf("  %d/%d", l.app.progress.Count(l.track), l.size())
	c.text(m, y, boldStyle.Render(name)+mutedStyle.Render(count))
	if c.w-2*m > len(name)+len(count)+len(status)+2 {
		c.right(c.w-m, y, headingStyle.Render(status))
	}
	return rows
}

// tiers draws the missions between the rows top and bottom. It returns the
// first row below them.
func (l *list) tiers(c *canvas, m, top, bottom int) int {
	tiers := mission.Tiers(l.track)
	perTier := tiers[0].Last
	inner, across, gap := c.w-2*m, 1, 0
	if inner >= 74 {
		across, gap = 2, 4
		if m < 4 { // the text of the rows lines up with the header
			m, inner, gap = m-1, inner+2, 2
		}
	}
	w := (inner - gap*(across-1)) / across
	down := len(tiers) / across

	// pitch is the number of rows for each mission. Three give the rows of
	// the mockup, with space around the text.
	pitch, space := 3, 1
	height := func() int { return down*(1+perTier*pitch+space) - space }
	for pitch > 1 && height() > bottom-top {
		pitch--
	}
	first := top
	if height() < bottom-top {
		first++
	}
	place := func(number int) (x, y int) {
		tier := (number - 1) / perTier
		x = m + tier%across*(w+gap)
		y = first + tier/across*(1+perTier*pitch+space) + 1 + (number-1)%perTier*pitch
		return x, y
	}

	// Scroll if the missions do not fit. The heading stays with the first
	// mission of its tier.
	_, y := place(l.cursor)
	above := y
	if (l.cursor-1)%perTier == 0 {
		above--
	}
	l.offset = max(l.offset, y+1-bottom)
	l.offset = min(l.offset, above-top)
	l.offset = max(min(l.offset, first+height()-bottom), 0)

	next := l.app.progress.Next(l.app.missions, l.track, nil)
	visible := func(y int) bool { return y >= top && y < bottom }
	for n := 1; n <= l.size(); n++ {
		x, y := place(n)
		y -= l.offset
		if tier := mission.TierOf(l.track, n); n == tier.First && visible(y-1) {
			style := fg(tierColor((n - 1) / perTier)).Bold(true)
			c.text(x+rowPad(w), y-1, style.Render(tier.Name))
			c.right(x+w-rowPad(w), y-1, style.Render(fmt.Sprintf("%d XP each", tier.XP)))
		}
		if visible(y) {
			l.row(c, n, x, y, w, pitch, next)
		}
	}
	return first + height()
}

func rowPad(w int) int {
	if w >= 50 {
		return 2
	}
	return 1
}

func (l *list) row(c *canvas, n, x, y, w, pitch int, next *mission.Mission) {
	m := l.mission(n)
	back, style, status := th.panel, fg(th.ink), ""
	name := mission.PlannedName(l.track, n)
	switch {
	case m == nil && name == "":
		name, style = "Not ready yet", fg(th.faint)
	case m == nil:
		style = fg(th.faint)
		if n == l.cursor {
			status = "Not ready yet"
		}
	case l.app.progress.IsDone(m.ID):
		name, style, status = plain(m.Name), mutedStyle, "Done"
	default:
		name = plain(m.Name)
		if m == next {
			status = "Next"
		}
	}
	if n == l.cursor {
		back, style = th.amber, fg(th.dark).Bold(true).Reverse(th.mono)
	}
	switch pitch {
	case 1:
		c.panel(x, 2*y, w, 2, back)
	case 2:
		c.panel(x, 2*y, w, 3, back)
	default:
		c.panel(x, 2*y+1, w, 5, back)
		y++
	}
	pad, number := rowPad(w), 4
	if w < 50 {
		number = 3
	}
	room := w - pad - number
	if status != "" {
		room -= pad + len(status) + 1
	}
	c.text(x+pad, y, style.Render(fmt.Sprintf("%-*d%s", number, n, ansi.Truncate(name, room, "…"))))
	c.right(x+w-pad, y, style.Render(status))
}

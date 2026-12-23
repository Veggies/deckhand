package ui

import (
	"image/color"
	"strings"
	"time"

	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"

	"deckhand/internal/scene"
)

// screen is one full-window view. Screens ask for other screens by returning
// a navigation message.
type screen interface {
	update(msg tea.Msg) tea.Cmd
	draw(c *canvas)
	// tick is how long to wait for the next frame, or 0 when nothing moves.
	tick() time.Duration
}

// action is a key the player can press on a screen.
type action struct {
	key   string  // as Bubble Tea names it
	label string  // as the player sees it
	help  string  // what it does
	msg   tea.Msg // what it sends
}

func pressed(actions []action, key string) tea.Cmd {
	for _, a := range actions {
		if a.key == key && a.msg != nil {
			return func() tea.Msg { return a.msg }
		}
	}
	return nil
}

func marginFor(width int) int {
	switch {
	case width >= 110:
		return 4
	case width >= 50:
		return 2
	}
	return 1
}

// artRows returns how tall the art is when room rows are free. The mockups
// show it 21 rows tall at 128 columns.
func artRows(width, room int) int {
	n := min(width*21/128, room)
	if n < 8 || width < 48 || th.basic {
		return 0
	}
	return n
}

// art draws the whale, the name of the course and two lines at the top right. y is negative
// when the art is partly scrolled away.
func (a *App) art(c *canvas, y, rows int, kind scene.Kind, name, accent, line string) {
	if y+rows <= 0 || rows == 0 {
		return
	}
	c.text(0, y, scene.Render(kind, c.w, rows, int(a.clock/scene.Interval)))
	m := marginFor(c.w)
	if c.w >= 110 && rows >= 14 {
		c.sign(m, 2*y+4, smallLetters, strings.ToUpper(name), th.ink)
	} else {
		c.text(m, y, boldStyle.Render(name))
	}
	if rows >= 19 {
		y++
	} else { // the second line would cross the mast
		if both := accent + "  " + line; len(both) < c.w*3/5 {
			c.right(c.w-m, y, line)
			c.right(c.w-m-len(line)-2, y, headingStyle.Render(accent))
			return
		}
		line = ""
	}
	c.right(c.w-m, y, headingStyle.Render(accent))
	c.right(c.w-m, y+1, line)
}

// doc is a screen of text that scrolls, below art that scrolls with it.
type doc struct {
	app *App
	// layout returns the height of the art and the text below it.
	layout func(width, rows int) (art int, text string)
	kind   scene.Kind
	name   string                       // the course
	corner func() (accent, line string) // the top right of the art
	bar    action                       // Enter, with help as the text on the bar
	keys   []action
	moving func() time.Duration // for screens where more than the art moves
	copy   func() string        // the text for the clipboard, without line breaks inside paragraphs

	offset int
	starts bool // Enter starts a mission
}

// toClipboard uses the clipboard of the system, and also asks the terminal,
// which is what works over SSH.
func (a *App) toClipboard(text string) tea.Cmd {
	return tea.Batch(tea.SetClipboard(text), func() tea.Msg {
		_ = a.clipboard(text)
		return nil
	})
}

// docSize returns the height of the part that scrolls and of the bar.
func docSize(height int) (rows, bar int) {
	switch {
	case height >= 30:
		return height - 7, 3
	case height >= 14:
		return height - 4, 1
	}
	return max(height-2, 1), 1
}

// barRows returns the first row of the bar and the row of the footer.
func barRows(height int) (bar, footer int) {
	switch {
	case height >= 30:
		return height - 6, height - 2
	case height >= 14:
		return height - 3, height - 1
	}
	return height - 2, height - 1
}

func (d *doc) update(msg tea.Msg) tea.Cmd {
	rows, _ := docSize(d.app.height)
	k, ok := msg.(tea.KeyPressMsg)
	if !ok {
		return nil
	}
	// Not on the screen, because it is only for rewriting the lessons.
	if k.String() == "c" && d.copy != nil {
		return d.app.toClipboard(d.copy())
	}
	if k.String() == "enter" {
		return func() tea.Msg { return d.bar.msg }
	}
	if cmd := pressed(d.keys, k.String()); cmd != nil {
		return cmd
	}
	switch k.String() {
	case "up", "k":
		d.offset--
	case "down", "j":
		d.offset++
	case "pgup", "b":
		d.offset -= rows - 2
	case "pgdown", "space", "f":
		d.offset += rows - 2
	case "home", "g":
		d.offset = 0
	case "end", "G":
		d.offset = 1 << 20
	}
	return nil
}

func (d *doc) draw(c *canvas) {
	m := marginFor(c.w)
	rows, bar := docSize(c.h)
	art, text := d.layout(c.w-2*m, rows)
	lines := strings.Split(text, "\n")
	gap := 1
	if art == 0 && c.h < 14 {
		gap = 0
	}
	total := art + gap + len(lines)
	d.offset = max(min(d.offset, total-rows), 0)

	accent, line := "", ""
	if d.corner != nil {
		accent, line = d.corner()
	}
	d.app.art(c, -d.offset, art, d.kind, d.name, accent, line)
	for i, l := range lines {
		if y := art + gap + i - d.offset; y >= 0 && y < rows {
			c.text(m, y, l)
		}
	}

	y, footer := barRows(c.h)
	c.bar(m, y, c.w-2*m, bar, d.bar.label, d.bar.help, "Enter")
	keys, right := d.keys, ""
	if total > rows {
		keys = append([]action{{label: "↑↓", help: "Scroll"}}, keys...)
		if d.offset < total-rows {
			right = mutedStyle.Render("More below")
		}
	}
	c.footer(m, footer, keys, right)
}

func (d *doc) tick() time.Duration {
	if d.moving != nil {
		if t := d.moving(); t > 0 {
			return t
		}
	}
	rows, _ := docSize(d.app.height)
	art, _ := d.layout(d.app.width-2*marginFor(d.app.width), rows)
	return d.app.sceneTick(art - d.offset)
}

// sceneTick is the time to the next frame of art with this many visible rows.
func (a *App) sceneTick(rows int) time.Duration {
	if rows <= 0 || a.settings.AnimationOff {
		return 0
	}
	return scene.Interval
}

// titleLine puts a title and a muted text at the two ends of a line. The
// muted text is left out when there is no room.
func titleLine(width int, title string, col color.Color, right string) string {
	s := fg(col).Bold(true).Render(title)
	room := width - lipgloss.Width(title) - lipgloss.Width(right)
	if room < 2 || right == "" {
		return wrap(s, width)
	}
	return s + strings.Repeat(" ", room) + mutedStyle.Render(right)
}

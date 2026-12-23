package ui

import (
	"image/color"
	"strings"

	"charm.land/lipgloss/v2"
	uv "github.com/charmbracelet/ultraviolet"
	"github.com/charmbracelet/x/ansi"
)

// canvas is the window as a grid of cells. Text without a background keeps
// the background that is already there, so it can lie on panels and the art.
type canvas struct {
	uv.ScreenBuffer
	w, h int
}

func newCanvas(w, h int) *canvas {
	c := &canvas{ScreenBuffer: uv.NewScreenBuffer(w, h), w: w, h: h}
	c.fill(0, 0, w, h, th.bg)
	return c
}

func (c *canvas) fill(x, y, w, h int, bg color.Color) {
	cell := uv.Cell{Content: " ", Width: 1, Style: uv.Style{Bg: bg}}
	for row := max(y, 0); row < min(y+h, c.h); row++ {
		for col := max(x, 0); col < min(x+w, c.w); col++ {
			c.SetCell(col, row, &cell)
		}
	}
}

// panel fills an area measured in half rows. A half row is as tall as a cell
// is wide, and the mockups are made of such squares.
func (c *canvas) panel(x, top, w, halves int, bg color.Color) {
	bottom := top + halves
	edge := func(row int, half string) {
		if !th.mono && !(th.basic && bg == th.panel) {
			c.text(x, row, fg(bg).Render(strings.Repeat(half, max(w, 0))))
		}
	}
	if top%2 != 0 {
		edge(top/2, "▄")
		top++
	}
	if bottom%2 != 0 {
		edge(bottom/2, "▀")
		bottom--
	}
	c.fill(x, top/2, w, (bottom-top)/2, bg)
}

// text draws s, which can have several lines and styles.
func (c *canvas) text(x, y int, s string) {
	for i, line := range strings.Split(s, "\n") {
		w := ansi.StringWidth(line)
		if y+i < 0 || y+i >= c.h || w == 0 {
			continue
		}
		part := uv.NewScreenBuffer(w, 1)
		uv.NewStyledString(line).Draw(part, part.Bounds())
		for col := range w {
			cell := part.CellAt(col, 0)
			if cell == nil || cell.Width == 0 || x+col < 0 || x+col+cell.Width > c.w {
				continue
			}
			cell = cell.Clone()
			if under := c.CellAt(x+col, y+i); cell.Style.Bg == nil && under != nil {
				cell.Style.Bg = under.Style.Bg
			}
			if cell.Style.Fg == nil {
				cell.Style.Fg = th.ink
			}
			c.SetCell(x+col, y+i, cell)
		}
	}
}

// right draws s so that it ends before column x.
func (c *canvas) right(x, y int, s string) { c.text(x-lipgloss.Width(s), y, s) }

// bar is the wide amber line at the bottom. It says what a key does.
func (c *canvas) bar(x, y, w, rows int, label, text, key string) {
	c.fill(x, y, w, rows, th.amber)
	style := fg(th.dark).Reverse(th.mono)
	pad := min(2, w/20)
	mid := y + rows/2
	s := style.Bold(true).Render(label)
	if room := w - 2*pad - len(key) - 4 - lipgloss.Width(label); room > 3 && text != "" {
		s += style.Render("  " + ansi.Truncate(text, room, "…"))
	}
	c.text(x+pad, mid, s)
	c.right(x+w-pad, mid, style.Bold(true).Render(key))
}

// footer draws the keys. If they do not fit, the last one stays, because it
// says how to leave. It reports whether there was room for right.
func (c *canvas) footer(x, y int, keys []action, right string) bool {
	room := c.w - 2*x
	width := func() int {
		n := -3
		for _, k := range keys {
			n += lipgloss.Width(k.label+" "+k.help) + 3
		}
		return n
	}
	for len(keys) > 1 && width() > room {
		keys = append(append([]action{}, keys[:len(keys)-2]...), keys[len(keys)-1])
	}
	fits := width()+3+lipgloss.Width(right) <= room
	if fits {
		c.right(x+room, y, right)
	}
	for _, k := range keys {
		s := k.label + " " + k.help
		c.text(x, y, mutedStyle.Render(s))
		x += lipgloss.Width(s) + 3
	}
	return fits
}

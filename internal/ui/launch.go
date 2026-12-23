package ui

import (
	"strings"
	"time"
)

// When the player starts a mission, light runs along the Start mission bar
// and throws sparks. The container already starts behind it, so this costs no
// time.
const (
	launchSweep    = 450 * time.Millisecond // the light crosses the bar
	launchTime     = 900 * time.Millisecond // until the next screen
	launchInterval = time.Second / 30
	launchEdge     = 14 // cells of glow behind the light
	launchSparks   = 26
)

// launch draws the briefing at time t after Enter.
func (d *doc) launch(c *canvas, t time.Duration) {
	d.draw(c)
	m := marginFor(c.w)
	_, rows := docSize(c.h)
	y, _ := barRows(c.h)
	w := c.w - 2*m

	part := min(float64(t)/float64(launchSweep), 1)
	head := int(part * float64(w+launchEdge))
	c.bar(m, y, w, rows, "Here we go!", "", "")
	if th.mono {
		return
	}
	for x := range w {
		col := th.amber
		switch behind := head - x; {
		case behind < 0:
		case th.basic || behind >= launchEdge:
			col = th.teal
		default:
			col = blend(th.ink, th.teal, float64(behind)/launchEdge)
		}
		for row := y; row < min(y+rows, c.h); row++ {
			if cell := c.CellAt(m+x, row); cell != nil {
				cell = cell.Clone()
				cell.Style.Bg = col
				c.SetCell(m+x, row, cell)
			}
		}
	}
	if rows < 3 || th.basic {
		return
	}
	for i := range launchSparks {
		// Each spark leaves the bar when the light passes it.
		at := w * (2*i + 1) / (2 * launchSparks)
		age := (t - launchSweep*time.Duration(at)/time.Duration(w)).Seconds()
		if age < 0 {
			continue
		}
		speed := 20 + float64(i*7%5)*5 // half rows in a second
		px := m + at + int(float64(i*5%7-3)*age*6)
		py := 2*y - 1 - int(speed*age-38*age*age)
		fade := age / 0.65
		if fade >= 1 || py >= 2*y || !c.blank(px, py/2) {
			continue
		}
		col := th.amber
		if i%3 == 0 {
			col = th.teal
		}
		c.px(px, py, 1, 1, blend(col, th.bg, fade*fade))
	}
}

// blank reports whether a cell has no text, so sparks never cover any.
func (c *canvas) blank(x, y int) bool {
	cell := c.CellAt(x, y)
	return cell != nil && strings.Trim(cell.Content, " ▀") == ""
}

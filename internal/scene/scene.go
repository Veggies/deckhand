// Package scene draws the Docker whale in the sea as half-block characters. One
// character is two pixels, one above the other.
package scene

import "time"

// Kind selects the time of day.
type Kind int

const (
	// Night has a moon and stars. Home uses it.
	Night Kind = iota
	// Sunrise is for Mission complete.
	Sunrise
)

// Interval is the time between frames. The steps of the animations in the mockups
// are multiples of it.
const Interval = 125 * time.Millisecond

// Render draws the scene in exactly width columns and height rows, without a trailing newline.
// Frame counts up from 0. The same arguments always give the same result.
// A setting that turns animation off always passes frame 0.
func Render(kind Kind, width, height, frame int) string {
	if width <= 0 || height <= 0 {
		return ""
	}
	frame = max(frame, 0)
	c := newCanvas(width, height*2)
	l := newLayout(width, height*2)
	if kind == Sunrise {
		drawBands(c, l)
		drawSun(c, l)
	} else {
		c.rect(0, 0, l.w, l.water, nightSky)
		drawStars(c, l)
		drawMoon(c, l)
	}
	drawSea(c, l, kind, frame)
	drawWhale(c, l, frame)
	drawCrest(c, l, kind, frame) // in front of the whale
	return c.String()
}

// layout holds the positions that depend on the size of the scene.
type layout struct {
	w, h   int // canvas size in pixels
	water  int // first row of the sea
	model  *model
	x, y   int // top left of the whale at rest
	whaleW int
	ox, oy int // where the drawing for a wide window starts
	// Moon and sun. The sun is counted from its left side.
	moonX, moonY, moonR int
	sunX                int
	sun                 []int
}

// The drawing for a wide window: 128 by 42 pixels, with the sea from row 25.
const (
	wideW, wideH, wideWater = 128, 42, 25
	whaleX                  = 46
)

func newLayout(w, h int) layout {
	l := layout{w: w, h: h}
	if w >= 92 && h >= large.height()+2 {
		l.model, l.whaleW = large, large.width()
		// The containers stay below the text at the top.
		top := min(wideWater-large.water, h-large.height()-2)
		if h > wideH {
			top += (h - wideH) * 2 / 3
		}
		l.y, l.water = top, top+large.water
		l.ox = (w - wideW) / 2
		if w < wideW {
			l.ox = (w-l.whaleW)*whaleX/(wideW-l.whaleW) - whaleX
		}
		l.oy = l.water - wideWater
		l.x = l.ox + whaleX
		l.moonR = 5
		if h < 38 {
			l.moonR = 4
		}
		l.moonX, l.moonY = min(l.ox+113, w-l.moonR-2), max(l.oy+14, l.moonR+3)
		l.sun = largeSun
		l.sunX = max(l.ox+6, 1)
		return l
	}

	l.model, l.moonR, l.sun = small, 2, smallSun
	if h > medium.height() && w >= 40 {
		l.model, l.moonR = medium, 3
	}
	m := l.model
	l.whaleW = m.width()
	l.x = max(w-l.whaleW, 0) / 3 // left of the text at the top right
	l.y = max(h-m.height()-1, 0) / 2
	l.water = l.y + m.water
	// The moon is to the right of the whale if there is space, otherwise to the left.
	l.moonX, l.moonY = l.x+l.whaleW+(w-l.x-l.whaleW)/2, min(l.moonR+3, l.water-l.moonR-1)
	if w-l.x-l.whaleW < 2*l.moonR+2 {
		l.moonX = max(l.x/2, l.moonR)
	}
	l.sunX = max((l.x-smallSun[len(smallSun)-1])/2, 0)
	return l
}

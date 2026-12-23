package scene

import "strconv"

// rgb is a colour as 0xRRGGBB.
type rgb uint32

// mix blends a towards b. Opacity is a percentage.
func mix(a, b rgb, opacity int) rgb {
	var out rgb
	for shift := 0; shift < 24; shift += 8 {
		p, q := int(a>>shift&255), int(b>>shift&255)
		out |= rgb((p*(100-opacity)+q*opacity+50)/100) << shift
	}
	return out
}

type canvas struct {
	w, h int
	px   []rgb
}

func newCanvas(w, h int) *canvas { return &canvas{w, h, make([]rgb, w*h)} }

func (c *canvas) set(x, y int, v rgb) {
	if x >= 0 && x < c.w && y >= 0 && y < c.h {
		c.px[y*c.w+x] = v
	}
}

// tint blends one pixel towards v.
func (c *canvas) tint(x, y int, v rgb, opacity int) {
	if x >= 0 && x < c.w && y >= 0 && y < c.h {
		p := &c.px[y*c.w+x]
		*p = mix(*p, v, opacity)
	}
}

func (c *canvas) rect(x, y, w, h int, v rgb) {
	for j := max(y, 0); j < min(y+h, c.h); j++ {
		for i := max(x, 0); i < min(x+w, c.w); i++ {
			c.px[j*c.w+i] = v
		}
	}
}

const none = rgb(1 << 24)

// String writes the canvas as half blocks. It changes a colour only when it has to.
func (c *canvas) String() string {
	b := make([]byte, 0, c.w*c.h*6)
	for y := 0; y+1 < c.h; y += 2 {
		if y > 0 {
			b = append(b, '\n')
		}
		top, bottom := c.px[y*c.w:(y+1)*c.w], c.px[(y+1)*c.w:(y+2)*c.w]
		fg, bg := none, none
		for x, t := range top {
			u := bottom[x]
			switch {
			case t == u:
				b = sgr(b, fg, bg, fg, t)
				bg = t
				b = append(b, ' ')
			case t == bg || u == fg:
				b = sgr(b, fg, bg, u, t)
				fg, bg = u, t
				b = append(b, "▄"...)
			default:
				b = sgr(b, fg, bg, t, u)
				fg, bg = t, u
				b = append(b, "▀"...)
			}
		}
		b = append(b, "\x1b[m"...)
	}
	return string(b)
}

func sgr(b []byte, fg, bg, newFg, newBg rgb) []byte {
	if fg == newFg && bg == newBg {
		return b
	}
	b = append(b, "\x1b["...)
	if fg != newFg {
		b = append(b, "38;2;"...)
		b = triplet(b, newFg)
		if bg != newBg {
			b = append(b, ';')
		}
	}
	if bg != newBg {
		b = append(b, "48;2;"...)
		b = triplet(b, newBg)
	}
	return append(b, 'm')
}

func triplet(b []byte, v rgb) []byte {
	b = strconv.AppendUint(b, uint64(v>>16&255), 10)
	b = append(b, ';')
	b = strconv.AppendUint(b, uint64(v>>8&255), 10)
	b = append(b, ';')
	return strconv.AppendUint(b, uint64(v&255), 10)
}

package scene

type seaColors struct{ surface, deep, crest, wave rgb }

var seas = map[Kind]seaColors{
	Night:   {0x134653, 0x0d3742, 0x7fd3bd, 0x2a6b78},
	Sunrise: {0x2f7f8c, 0x256b78, 0xf8cf8a, 0x58a5ab},
}

// drawSea paints the water. The lower half is darker.
func drawSea(c *canvas, l layout, kind Kind, frame int) {
	v := seas[kind]
	depth := l.h - l.water
	light := (depth + 1) / 2
	c.rect(0, l.water, l.w, light, v.surface)
	c.rect(0, l.water+light, l.w, depth-light, v.deep)
	// Every second row has waves. The dark water has fainter ones.
	for i := 1; i*2 < depth; i++ {
		if i*2 >= light {
			drawWaves(c, l, i, v.surface, frame)
		} else {
			drawWaves(c, l, i, v.wave, frame)
		}
	}
}

func drawCrest(c *canvas, l layout, kind Kind, frame int) {
	drawWaves(c, l, 0, seas[kind].crest, frame)
}

// drawWaves draws waves that are 4 wide and 8 apart. Rows further down move
// slower.
func drawWaves(c *canvas, l layout, i int, v rgb, frame int) {
	shift := (l.ox%8 + 8 + i*3 + frame/(5+2*i)) % 8
	for x := shift - 8; x < l.w; x += 8 {
		c.rect(x, l.water+i*2, 4, 1, v)
	}
}

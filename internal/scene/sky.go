package scene

const (
	nightSky  = rgb(0x0f303b)
	star      = rgb(0x5f8a92)
	moonLight = rgb(0xf7dfa0)
	sunLight  = rgb(0xfff0c2)
)

// stars are the positions around the large whale.
var stars = [][2]int{{34, 3}, {47, 5}, {84, 3}, {40, 14}, {12, 17}, {20, 12}, {5, 22}}

// hash gives a steady pseudo-random number for a position.
func hash(a, b int) int {
	h := uint32(a)*0x9e3779b1 ^ uint32(b)*0x85ebca77
	h = (h ^ h>>15) * 0x2c1b3c6d
	h = (h ^ h>>12) * 0x297a2d39
	return int((h ^ h>>15) & 0x7fffffff)
}

func abs(n int) int { return max(n, -n) }

func drawStars(c *canvas, l layout) {
	big := l.model.big
	if big {
		for _, s := range stars {
			c.set(l.ox+s[0], l.oy+s[1], star)
		}
	}
	// The sky around them gets stars of the same density: at most one in each block.
	const bw, bh = 18, 9
	for by := -4; by*bh < 24; by++ {
		for bx := -8; bx < 16; bx++ {
			h := hash(bx+60, by+31)
			if h%4 == 0 {
				continue
			}
			x, y := bx*bw+h>>4%bw, by*bh+h>>9%bh
			if y > 21 || big && x >= -1 && x <= wideW && y >= 0 {
				continue
			}
			x, y = l.ox+x, l.water-wideWater+y
			if abs(x-l.moonX) <= l.moonR+2 && abs(y-l.moonY) <= l.moonR+2 {
				continue
			}
			c.set(x, y, star)
		}
	}
}

// moons are the half widths of the rows of a moon, from the top to the middle.
var moons = map[int][]int{
	2: {1, 2},
	3: {1, 2, 3},
	4: {2, 3, 4, 4},
	5: {2, 3, 4, 5, 5},
}

func drawMoon(c *canvas, l layout) {
	for i, half := range moons[l.moonR] {
		c.rect(l.moonX-half, l.moonY-l.moonR+i, 2*half, 1, moonLight)
		c.rect(l.moonX-half, l.moonY+l.moonR-1-i, 2*half, 1, moonLight)
	}
}

// The widths of the rows of the sun, from the top to the sea.
var (
	largeSun = []int{8, 14, 18, 20, 22, 24, 24, 24}
	smallSun = []int{6, 10, 12, 12}
)

func drawSun(c *canvas, l layout) {
	n := len(l.sun)
	for i, w := range l.sun {
		c.rect(l.sunX+(l.sun[n-1]-w)/2, l.water-n+i, w, 1, sunLight)
	}
}

// drawBands draws the sunrise, which has 33 rows at full height. The bands keep their share of the sky at other heights.
func drawBands(c *canvas, l layout) {
	for _, b := range []struct {
		top   int
		color rgb
	}{{0, 0x2b4a60}, {11, 0x6d6478}, {17, 0xc9796a}, {23, 0xeb9c66}, {28, 0xf8cf8a}} {
		y := b.top * l.water / 33
		c.rect(0, y, l.w, l.water-y, b.color)
	}
}

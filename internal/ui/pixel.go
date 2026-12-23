package ui

import (
	"image/color"
	"strings"

	"charm.land/lipgloss/v2"
	uv "github.com/charmbracelet/ultraviolet"
)

// px fills an area measured in pixels, as in the mockups. A cell is one pixel
// wide and two high. The other half of a cell keeps its colour.
func (c *canvas) px(x, y, w, h int, col color.Color) {
	if th.few {
		col = greyed(col)
	}
	for j := max(y, 0); j < min(y+h, 2*c.h); j++ {
		for i := max(x, 0); i < min(x+w, c.w); i++ {
			up, down := c.halves(i, j/2)
			if j%2 == 0 {
				up = col
			} else {
				down = col
			}
			cell := uv.Cell{Content: "▀", Width: 1, Style: uv.Style{Fg: up, Bg: down}}
			if up == down {
				cell = uv.Cell{Content: " ", Width: 1, Style: uv.Style{Bg: down}}
			}
			c.SetCell(i, j/2, &cell)
		}
	}
}

// greyed replaces a dark, weak colour by a grey. The nearest of the 256 colours
// would be a strong blue or teal.
func greyed(col color.Color) color.Color {
	r, g, b, _ := col.RGBA()
	low, high := min(r, g, b)>>8, max(r, g, b)>>8
	if high >= 0x70 || high-low >= 0x40 {
		return col
	}
	grey := uint8((r + g + b) / 3 >> 8)
	return color.RGBA{grey, grey, grey, 0xff}
}

// halves returns the colours of the two pixels in a cell.
func (c *canvas) halves(x, y int) (up, down color.Color) {
	cell := c.CellAt(x, y)
	switch cell.Content {
	case "▀":
		return cell.Style.Fg, cell.Style.Bg
	case "▄":
		return cell.Style.Bg, cell.Style.Fg
	}
	return cell.Style.Bg, cell.Style.Bg
}

// pixels draws an icon with the given colours.
func (c *canvas) pixels(x, y int, i icon, colors func(byte) color.Color) {
	for j, row := range i {
		for k, p := range []byte(row) {
			if p != '.' {
				c.px(x+k, y+j, 1, 1, colors(p))
			}
		}
	}
}

func one(col color.Color) func(byte) color.Color { return func(byte) color.Color { return col } }

// The letters of the signs. A new word can need letters that are not here yet,
// and a test checks the words in use.
var bigLetters = letters(map[rune]string{
	'A': "01110 10001 10001 11111 10001 10001 10001",
	'C': "01111 10000 10000 10000 10000 10000 01111",
	'D': "11110 10001 10001 10001 10001 10001 11110",
	'E': "11111 10000 10000 11110 10000 10000 11111",
	'H': "10001 10001 10001 11111 10001 10001 10001",
	'K': "10001 10010 10100 11000 10100 10010 10001",
	'N': "10001 11001 10101 10011 10001 10001 10001",
	'O': "01110 10001 10001 10001 10001 10001 01110",
	'P': "11110 10001 10001 11110 10000 10000 10000",
	'R': "11110 10001 10001 11110 10100 10010 10001",
	'S': "01111 10000 10000 01110 00001 00001 11110",
	'G': "01111 10000 10000 10011 10001 10001 01111",
	'I': "111 010 010 010 010 010 111",
	'L': "10000 10000 10000 10000 10000 10000 11111",
	'M': "10001 11011 10101 10101 10001 10001 10001",
	'T': "11111 00100 00100 00100 00100 00100 00100",
	'Y': "10001 10001 01010 00100 00100 00100 00100",
	' ': "000 000 000 000 000 000 000",
	'0': "0110 1001 1001 1001 1001 1001 0110",
	'1': "0010 0110 0010 0010 0010 0010 0111",
	'2': "0110 1001 0001 0010 0100 1000 1111",
	'3': "1110 0001 0001 0110 0001 0001 1110",
	'4': "1001 1001 1001 1111 0001 0001 0001",
	'5': "1111 1000 1110 0001 0001 1001 0110",
	'6': "0110 1000 1000 1110 1001 1001 0110",
	'7': "1111 0001 0001 0010 0010 0100 0100",
	'8': "0110 1001 1001 0110 1001 1001 0110",
	'9': "0110 1001 1001 0111 0001 0001 0110",
	'/': "001 001 010 010 010 100 100",
})

var smallLetters = letters(map[rune]string{
	'C': "0111 1000 1000 1000 0111",
	'D': "1110 1001 1001 1001 1110",
	'E': "1111 1000 1110 1000 1111",
	'K': "1001 1010 1100 1010 1001",
	'O': "0110 1001 1001 1001 0110",
	'R': "1110 1001 1110 1010 1001",
	'A': "0110 1001 1111 1001 1001",
	'G': "0111 1000 1011 1001 0111",
	'H': "1001 1001 1111 1001 1001",
	'I': "111 010 010 010 111",
	'L': "1000 1000 1000 1000 1111",
	'M': "10001 11011 10101 10001 10001",
	'N': "1001 1101 1011 1001 1001",
	'P': "1110 1001 1110 1000 1000",
	'S': "0111 1000 0110 0001 1110",
	'T': "111 010 010 010 010",
	'Y': "101 101 010 010 010",
	' ': "00 00 00 00 00",
	'0': "111 101 101 101 111",
	'1': "010 110 010 010 111",
	'2': "111 001 111 100 111",
	'3': "111 001 011 001 111",
	'4': "101 101 111 001 001",
	'5': "111 100 111 001 111",
	'6': "111 100 111 101 111",
	'7': "111 001 001 010 010",
	'8': "111 101 111 101 111",
	'9': "111 101 111 001 111",
	'/': "001 001 010 100 100",
})

func letters(rows map[rune]string) map[rune]icon {
	font := map[rune]icon{}
	for r, s := range rows {
		font[r] = strings.Fields(strings.ReplaceAll(s, "0", "."))
	}
	return font
}

// sign writes a word in pixels and returns the column after it.
func (c *canvas) sign(x, y int, font map[rune]icon, word string, col color.Color) int {
	for _, r := range word {
		c.pixels(x, y, font[r], one(col))
		x += font[r].width() + 1
	}
	return x
}

// signWidth returns the width of a word in pixels.
func signWidth(font map[rune]icon, word string) int {
	w := -1
	for _, r := range word {
		w += font[r].width() + 1
	}
	return w
}

var hex = lipgloss.Color

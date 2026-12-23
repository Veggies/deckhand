package ui

import (
	"image/color"
	"strings"

	"charm.land/lipgloss/v2"
)

// icon is pixel art. Each letter is a key of iconColors, and a dot is empty.
// A cell shows two pixels, one above the other.
type icon []string

func newIcon(art string) icon { return strings.Split(strings.Trim(art, "\n"), "\n") }

func (i icon) width() int { return len(i[0]) }

var iconColors = map[byte]color.Color{
	'b': lipgloss.Color("#2496ed"), 'n': lipgloss.Color("#1b74bd"), 'u': lipgloss.Color("#a9dbe8"), // whale
	's': lipgloss.Color("#b9c2cc"), 'p': lipgloss.Color("#8b95a1"), 'm': lipgloss.Color("#3c6eb4"), // seals and water
	'r': lipgloss.Color("#e5262a"),
	'o': lipgloss.Color("#f38b00"), 'g': lipgloss.Color("#a9bccb"), // rings
	'w': lipgloss.Color("#ffffff"), 'k': lipgloss.Color("#16262b"),
}

// The large icons fit in 16 by 12 pixels and the small ones in 11 by 8, which
// is the space on the screen of a cabinet.
var largeIcons = map[string]icon{
	"docker": newIcon(`
....u.u.........
.....u..........
.....u.......b.b
..bbbbbb.....bbb
.bbbbbbbb.....b.
bbbbbbbbbb...bb.
bbkbbbbbbbbbbbb.
bbbbbbbbbbbbbb..
wwwwbbnnbbbb....
.wwwwwnnnbb.....`),
	"podman": newIcon(`
...sssss........
..sssssss.......
.sssssssss......
.sskssskss......
.sskssskss..ppp.
.sssskssss.ppppp
.sswwkwwss.pkpkp
.swwwwwwws.ppkpp
.ssswwwsss.pwwwp
mmmmmmmmmmmmmmmm
..mmmmm..mmmmm..`),
	"ansible": newIcon(`
...rrrrr...
.rrrrrrrrr.
.rrrrwrrrr.
rrrrwwwrrrr
rrrrwrwrrrr
rrrwwrwwrrr
rrrwwwwwrrr
rrwwrrrwwrr
.rwwrrrwwr.
.rrrrrrrrr.
...rrrrr...`),
	"chef": newIcon(`
...ooooo...
.ooooooooo.
.oo.....gg.
oo..gggg...
oo.gg......
oo.gg......
gg.gg......
gg..gggg...
.oo.....oo.
.ooooooooo.
...ooooo...`),
}

var smallIcons = map[string]icon{
	"docker": newIcon(`
..u.u......
...u....b.b
.bbbbb..bbb
bbbbbbb..b.
bkbbbbbbbbb
bbbbbbbbbb.
wwwbbnbbb..
.wwwnnbb...`),
	"podman": newIcon(`
.sssss.....
sssssss....
sksssks....
sksssks....
sssksss.pp.
swwkwwspppp
swwwwwspkkp
mmmmmmmmmmm`),
	"ansible": newIcon(`
..rrrrr..
.rrrwrrr.
rrrwrwrrr
rrrwrwrrr
rrwwwwwrr
rrwrrrwrr
.rwrrrwr.
..rrrrr..`),
	"chef": newIcon(`
..ooooo..
.oo...gg.
oo..ggg..
oo.gg....
gg.gg....
oo..ggg..
.oo...oo.
..ooooo..`),
}

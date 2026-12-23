package ui

import (
	"fmt"
	"image/color"
	"slices"
	"time"

	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"

	"deckhand/internal/mission"
	"deckhand/internal/progress"
	"deckhand/internal/scene"
)

// appName is a placeholder. On the first screen it is a sign in two colours.
const appName = "Deckhand"

var signWords = [2]string{"DECK", "HAND"}

// tool is a course, and a cabinet on the first screen.
type tool struct {
	track string
	about string
	ready bool // the course is in the game
	look  cabinetLook
}

// cabinetLook holds the colours of a cabinet.
type cabinetLook struct {
	marquee, body, side, screen, floor color.Color
	name, stick, slot                  color.Color
	buttons                            [3]color.Color
	icon                               func(byte) color.Color
}

// off is a cabinet that is not switched on, because its course comes later.
var off = cabinetLook{
	marquee: hex("#2b4650"), body: hex("#1d3640"), side: hex("#172c35"), screen: hex("#0b1a21"), floor: hex("#0b1a21"),
	name: hex("#7f9ba2"), stick: hex("#38525b"), slot: hex("#38525b"),
	buttons: [3]color.Color{hex("#38525b"), hex("#38525b"), hex("#38525b")},
	icon: func(p byte) color.Color {
		if p == 'k' || p == 'w' {
			return hex("#0b1a21")
		}
		return hex("#223c46")
	},
}

var tools = []tool{
	{"docker", "Containers, from beginner to advanced", true, cabinetLook{
		marquee: hex("#2496ed"), body: hex("#1d5a86"), side: hex("#15425f"), screen: hex("#0c2a38"), floor: hex("#17566a"),
		name: hex("#16262b"), stick: hex("#e5262a"), slot: hex("#f0b94d"),
		buttons: [3]color.Color{hex("#f0b94d"), hex("#e98a7b"), hex("#7fd3bd")},
		icon:    func(p byte) color.Color { return iconColors[p] },
	}},
	{"ansible", "This course isn't ready yet.", false, off},
	{"podman", "This course isn't ready yet.", false, off},
	{"chef", "This course isn't ready yet.", false, off},
}

// home is the first screen: an arcade with a cabinet for each tool.
type home struct {
	app      *App
	selected int // index in tools
}

// choose selects the course the player used last.
func (h *home) choose() {
	h.selected = max(slices.IndexFunc(tools, func(t tool) bool { return t.ready && t.track == h.app.progress.LastTrack }), 0)
}

func (a *App) motionKey() action {
	if a.settings.AnimationOff {
		return action{"a", "A", "Animation on", animationMsg{}}
	}
	return action{"a", "A", "Animation off", animationMsg{}}
}

func (h *home) keys() []action {
	return []action{
		{label: "←→", help: "Choose tool"},
		h.app.motionKey(),
		{"esc", "Esc", "Quit", tea.QuitMsg{}},
	}
}

// enter opens the selected course, or does nothing if it comes later.
func (h *home) enter() tea.Msg {
	if t := tools[h.selected]; t.ready {
		return worldMsg{t.track}
	}
	return nil
}

func (h *home) update(msg tea.Msg) tea.Cmd {
	switch msg := msg.(type) {
	case tea.KeyPressMsg:
		switch msg.String() {
		case "left", "h", "up", "k":
			h.selected = max(h.selected-1, 0)
		case "right", "l", "down", "j":
			h.selected = min(h.selected+1, len(tools)-1)
		case "enter":
			return h.enter
		default:
			return pressed(h.keys(), msg.String())
		}
	}
	return nil
}

// cabinetSize says where the parts of a cabinet are, in pixels from its top.
type cabinetSize struct {
	height, marquee int
	screen, screenH int // the frame of the screen
	border          int // from the side of the cabinet to that frame
	panel, panelH   int // the part with the stick and the buttons
	base            int // the text or the coin slots below it
	icons           map[string]icon
}

var (
	largeCabinet = cabinetSize{38, 6, 8, 17, 2, 27, 5, 34, largeIcons}
	smallCabinet = cabinetSize{26, 4, 5, 12, 1, 18, 4, 23, smallIcons}
)

// homeLayout says where things are, in pixels, and in rows for text. From the
// top: the name, the sign that says how to start, the progress of the course,
// and the cabinets.
type homeLayout struct {
	lines    bool // one line for each tool instead of cabinets
	size     cabinetSize
	w, step  int // width of a cabinet, and from one to the next
	x, y     int // the first cabinet
	floor    int // the first and last pixel of the floor
	floorEnd int
	sign     int           // the first pixel of the name
	signFont map[rune]icon // nil when the name is only text
	play     int           // the first pixel of the sign that says how to start
	playH    int
	playFont map[rune]icon
	done     int // the first pixel of the progress bar
	doneH    int
	doneText int // the row of the text below it
	bar      int // the row of the bar for small windows
	footer   int
}

func (h *home) layout(width, height int) homeLayout {
	m := marginFor(width)
	if width < 72 || height < 24 || th.basic {
		l := homeLayout{lines: true, bar: height - 3, footer: height - 1}
		if height < 11 {
			l.bar = height - 2
		}
		return l
	}
	l := homeLayout{footer: height - 1, size: smallCabinet, playH: 7, playFont: smallLetters, doneH: 2}
	if height >= 28 {
		l.footer = height - 2
	}
	if width >= 106 && height >= 36 {
		l.size, l.playH, l.playFont, l.doneH = largeCabinet, 11, bigLetters, 3
	}
	l.floorEnd = 2*l.footer - 2
	if l.footer == height-1 {
		l.floorEnd++
	}
	lowest := l.floorEnd - 2 - l.size.height
	// The name is text, so its row must be in the middle of the marquee.
	wrong := (l.size.marquee / 2) % 2
	if lowest%2 == wrong {
		lowest--
	}

	// The largest name that fits above the rest.
	below := func(play int) int { // the first pixel for the cabinets
		l.play, l.done = play, play+l.playH+1
		l.doneText = (l.done + l.doneH + 1) / 2
		return 2*l.doneText + 3
	}
	switch {
	case below(11) <= lowest:
		l.sign, l.signFont = 2, bigLetters
	case below(9) <= lowest:
		l.sign, l.signFont = 2, smallLetters
	default:
		below(3)
	}
	// Tall windows get more space around everything.
	space := lowest - (2*l.doneText + 3)
	shift := space / 4
	if l.signFont != nil {
		l.sign += shift / 2 * 2
	}
	below(l.play + shift/2*2)
	l.y = lowest - space/4/2*2
	l.floor = l.y + l.size.height - 1

	n := len(tools)
	gap := 4
	if width < 106 {
		gap = 2
	}
	l.w = min((width-2*m-gap*(n-1))/n, 27)
	l.step = min((width-2*m-l.w)/(n-1), l.w+10)
	l.x = (width - l.step*(n-1) - l.w) / 2
	return l
}

func (h *home) draw(c *canvas) {
	a, l, m := h.app, h.layout(c.w, c.h), marginFor(c.w)
	xp := a.progress.XP()
	level, left := progress.Level(xp)
	accent, line := fmt.Sprintf("Level %d", level), fmt.Sprintf("%d XP, %d to level %d", xp, left, level+1)
	switch {
	case l.lines:
		h.lines(c, m)
	default:
		h.arcade(c, l)
	}
	if l.signFont != nil {
		x := c.sign(m, l.sign, l.signFont, signWords[0], th.amber)
		c.sign(x, l.sign, l.signFont, signWords[1], th.coral)
		c.right(c.w-m, l.sign/2+1, headingStyle.Render(accent))
		c.right(c.w-m, l.sign/2+2, line)
	} else {
		c.text(m, 0, headingStyle.Render(appName))
		if full := accent + "  " + line; len(full)+len(appName)+2 <= c.w-2*m {
			c.right(c.w-m, 0, line)
			c.right(c.w-m-len(line)-2, 0, headingStyle.Render(accent))
		} else {
			c.right(c.w-m, 0, headingStyle.Render(fmt.Sprintf("%s, %d XP", accent, xp)))
		}
	}

	t := tools[h.selected]
	if l.lines {
		key := ""
		if t.ready {
			key = "Press Enter to play"
		}
		c.bar(m, l.bar, c.w-2*m, 1, mission.TrackName(t.track), t.about, key)
		c.footer(m, l.footer, h.keys(), "")
		return
	}
	h.play(c, l, t, m, c.w-2*m)
	h.progress(c, l, t, m, c.w-2*m)
	c.footer(m, l.footer, h.keys(), "")
}

// play draws the large sign under the name, with lights that run around it and
// a shine that crosses it.
func (h *home) play(c *canvas, l homeLayout, t tool, x, w int) {
	back, front, text := th.amber, th.dark, "PRESS ENTER TO PLAY"
	if !t.ready {
		back, front, text = off.body, off.name, "COMING SOON"
	}
	if signWidth(l.playFont, text) > w-6 {
		text = "PRESS ENTER"
	}
	c.px(x, l.play, w, l.playH, back)
	moving := t.ready && !h.app.settings.AnimationOff
	time10 := int(h.app.clock / (100 * time.Millisecond))
	if moving {
		// The shine is slanted. It crosses the sign in one second out of two.
		at := int(h.app.clock%(2*time.Second)*time.Duration(w+20)/time.Second) - 10
		for j := range l.playH {
			for i := range 6 {
				if col := at + i - j/2; col >= 0 && col < w {
					c.px(x+col, l.play+j, 1, 1, hex("#ffe7a8"))
				}
			}
		}
	}
	c.sign(x+(w-signWidth(l.playFont, text))/2, l.play+(l.playH-len(l.playFont['E']))/2, l.playFont, text, front)
	if moving {
		for i := range 2*(w+l.playH) - 4 {
			px, py, _, _ := around(i, w, l.playH)
			col := hex("#8f3b2a")
			if ((i-time10)%6+6)%6 < 3 {
				col = hex("#fff3cf")
			}
			c.px(x+px, l.play+py, 1, 1, col)
		}
	}
}

// progress draws a bar with a part for each mission, in the colours of the
// tiers. The part of the next mission blinks.
func (h *home) progress(c *canvas, l homeLayout, t tool, x, w int) {
	a, n := h.app, mission.Size(t.track)
	size := (w+1)/n - 1
	left := x + (w-n*(size+1)+1)/2
	next := a.progress.Next(a.missions, t.track, nil)
	for i := range n {
		tier := i / (n / len(mission.Tiers(t.track)))
		col := off.marquee
		switch {
		case !t.ready:
		case a.progress.IsDone(mission.ID(t.track, i+1)):
			col = tierColor(tier)
		case next != nil && next.Track == t.track && next.Number == i+1 && !a.settings.AnimationOff && a.clock/(500*time.Millisecond)%2 == 1:
			col = blend(tierColor(tier), off.marquee, 0.4)
		}
		c.px(left+i*(size+1), l.done, size, l.doneH, col)
	}
	if !t.ready {
		c.text(x+(w-len(t.about))/2, l.doneText, mutedStyle.Render(t.about))
		return
	}
	count := fmt.Sprintf("%d of %d missions complete", a.progress.Count(t.track), n)
	c.text(x+(w-len(count))/2, l.doneText, boldStyle.Render(count))
}

// arcade draws the room and the cabinets.
func (h *home) arcade(c *canvas, l homeLayout) {
	c.px(0, 0, c.w, l.floor, hex("#0f2733"))
	c.px(0, l.floor, c.w, l.floorEnd-l.floor, hex("#0a1c25"))
	for row := 0; l.floor+2*row < l.floorEnd; row++ {
		tile, shift := hex("#143642"), 6*(row%2)
		if row%3 == 2 {
			tile = hex("#10303b")
		}
		for x := -4 + shift; x < c.w; x += 12 {
			c.px(x, l.floor+2*row, 6, min(2, l.floorEnd-l.floor-2*row), tile)
		}
	}
	for i, t := range tools {
		h.cabinet(c, l, t, l.x+i*l.step, i == h.selected)
	}
}

func (h *home) cabinet(c *canvas, l homeLayout, t tool, x int, selected bool) {
	s, k, y, w := l.size, t.look, l.y, l.w
	frame := 0
	if t.ready && !h.app.settings.AnimationOff {
		frame = int(h.app.clock / scene.Interval)
	}
	if selected {
		h.glow(c, l, x, t.ready)
	}
	c.px(x, y, w, s.height, k.side)
	c.px(x+1, y+s.marquee+1, w-2, s.height-s.marquee-1, k.body)
	c.px(x, y, w, s.marquee, k.marquee)

	// The screen, with water below the icon when it is on.
	b := s.border
	c.px(x+b, y+s.screen, w-2*b, s.screenH, k.side)
	inX, inY, inW, inH := x+b+1, y+s.screen+1, w-2*b-2, s.screenH-2
	c.px(inX, inY, inW, inH, k.screen)
	art := s.icons[t.track]
	top := inY + (inH-len(art))/2
	if t.ready {
		c.px(inX, inY+inH-2, inW, 2, k.floor)
		top = inY + inH - 2 - len(art)
		if frame/8%2 == 1 { // the icon moves up and down on the water
			top++
		}
	}
	c.pixels(x+(w-art.width())/2, top, art, k.icon)

	// The stick and the buttons. The buttons go dark one after the other.
	p := y + s.panel
	c.px(x, p, w, s.panelH-1, k.marquee)
	c.px(x, p+s.panelH-1, w, 1, k.side)
	stick := x + w*6/27
	c.px(stick, p, 1, 2, th.dark)
	c.px(stick, p-2, 2, 2, k.stick)
	for i, col := range k.buttons {
		if t.ready && frame/4%4 == i+1 {
			col = k.body
		}
		c.px(x+w*14/27+3*i, p+1, 2, 2, col)
	}

	name, sign := mission.TrackName(t.track), fg(k.name).Bold(true)
	row, count := (y+s.marquee/2)/2, h.app.count(t)
	if !t.ready {
		c.text(x+(w-len(name))/2, row, sign.Render(name))
		c.text(x+(w-len(count))/2, (y+s.base)/2, fg(k.name).Render(count))
		return
	}
	c.text(x+2, row, sign.Render(name))
	c.right(x+w-2, row, sign.Render(count))
	for _, slot := range []int{-3, 3} {
		c.px(x+w/2+slot, y+s.base-1, 1, 3, k.slot)
	}
}

const (
	glowInterval = 50 * time.Millisecond
	glowSpeed    = 60 // pixels in a second
	glowTail     = 22
)

// glow draws the frame of the selected cabinet, with two lights that race
// around it. Without animation it is the plain frame of the mockup.
func (h *home) glow(c *canvas, l homeLayout, x int, ready bool) {
	s := l.size
	left, top, w, height := x-1, l.y-1, l.w+2, s.height+2
	if h.app.settings.AnimationOff {
		c.px(left, top, w, height-1, th.amber)
		c.px(left, top+height-1, w, 1, hex("#3b4a3a"))
		return
	}
	base, near, far := hex("#6b5426"), hex("#f0b94d"), hex("#e98a7b")
	if !ready {
		base, near, far = hex("#38525b"), hex("#7f9ba2"), hex("#4f7982")
	}
	round := 2*(w+height) - 4
	head := int(h.app.clock * glowSpeed / time.Second)
	for i := range round {
		// How far this pixel is behind the closest light.
		behind := ((head-i)%(round/2) + round/2) % (round / 2)
		px, py, dx, dy := around(i, w, height)
		px, py = left+px, top+py
		col := base
		switch {
		case behind < 3:
			col = blend(near, color.White, 0.8)
		case behind < glowTail/2:
			col = blend(near, far, float64(behind)/(glowTail/2))
		case behind < glowTail:
			col = blend(far, base, float64(behind-glowTail/2)/(glowTail/2))
		}
		c.px(px, py, 1, 1, col)
		// The large cabinets have room for light on the wall around them.
		if s.border == 2 && behind < glowTail/2 && px+dx >= 0 && px+dx < c.w {
			up, down := c.halves(px+dx, (py+dy)/2)
			under := up
			if (py+dy)%2 != 0 {
				under = down
			}
			c.px(px+dx, py+dy, 1, 1, blend(near, under, 0.45+0.55*float64(behind)/(glowTail/2)))
		}
	}
}

// around returns pixel i of a frame, clockwise from the top left, and the
// direction that points away from the frame there.
func around(i, w, h int) (x, y, dx, dy int) {
	switch {
	case i < w-1:
		return i, 0, 0, -1
	case i < w+h-2:
		return w - 1, i - (w - 1), 1, 0
	case i < 2*w+h-3:
		return w - 1 - (i - (w + h - 2)), h - 1, 0, 1
	}
	return 0, h - 1 - (i - (2*w + h - 3)), -1, 0
}

// blend mixes two colours. part is how much of b there is, from 0 to 1.
func blend(a, b color.Color, part float64) color.Color {
	r1, g1, b1, _ := a.RGBA()
	r2, g2, b2, _ := b.RGBA()
	mix := func(p, q uint32) uint8 { return uint8((float64(p)*(1-part) + float64(q)*part) / 256) }
	return color.RGBA{mix(r1, r2), mix(g1, g2), mix(b1, b2), 0xff}
}

// count returns the counter of a tool, for example "3/20".
func (a *App) count(t tool) string {
	if !t.ready {
		return "Coming soon"
	}
	return fmt.Sprintf("%d/%d", a.progress.Count(t.track), mission.Size(t.track))
}

func (h *home) lines(c *canvas, m int) {
	top := 2
	if c.h < 11 {
		top = 1
	}
	for i, t := range tools {
		col, right := th.track(t.track), fg(th.ink)
		if !t.ready {
			col, right = th.faint, fg(th.faint)
		}
		c.line(m, top+i, c.w-2*m, mission.TrackName(t.track), h.app.count(t), col, right, i == h.selected)
	}
}

// line draws a choice in a small window.
func (c *canvas) line(x, y, w int, name, right string, col color.Color, rightStyle lipgloss.Style, selected bool) {
	style := fg(col)
	if selected {
		c.fill(x, y, w, 1, th.selected)
		style, rightStyle = fg(th.dark), fg(th.dark)
	}
	c.text(x+1, y, style.Bold(true).Reverse(th.mono && selected).Render(name))
	if w >= 24 {
		c.right(x+w-1, y, rightStyle.Render(right))
	}
}

func (h *home) tick() time.Duration {
	if h.app.settings.AnimationOff || h.layout(h.app.width, h.app.height).lines {
		return 0
	}
	return glowInterval
}

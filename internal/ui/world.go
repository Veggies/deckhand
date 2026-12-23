package ui

import (
	"fmt"
	"image/color"
	"time"

	tea "charm.land/bubbletea/v2"
	"charm.land/lipgloss/v2"

	"deckhand/internal/mission"
	"deckhand/internal/progress"
	"deckhand/internal/scene"
)

// world is the main screen of a course, with a card for each tier.
type world struct {
	app      *App
	track    string
	selected int // index in the tiers
}

// open shows a course and selects the tier to continue with.
func (w *world) open(track string) {
	w.track, w.selected = track, 0
	if n := w.app.progress.Next(w.app.missions, track, nil); n != nil && n.Track == track {
		for i, t := range mission.Tiers(track) {
			if n.Number >= t.First && n.Number <= t.Last {
				w.selected = i
			}
		}
	}
}

func (w *world) tier() mission.Tier { return mission.Tiers(w.track)[w.selected] }

// next returns the first unfinished mission of the selected tier, or nil.
func (w *world) next() *mission.Mission {
	t := w.tier()
	for _, m := range w.app.missions {
		if m.Track == w.track && m.Number >= t.First && m.Number <= t.Last && !w.app.progress.IsDone(m.ID) {
			return m
		}
	}
	return nil
}

// missions opens the list at the selected tier.
func (w *world) missions() tea.Msg {
	if n := w.next(); n != nil {
		return listMsg{w.track, n.Number}
	}
	return listMsg{w.track, w.tier().First}
}

func (w *world) enter() tea.Msg {
	if n := w.next(); n != nil {
		return briefingMsg{n}
	}
	return w.missions()
}

func (w *world) keys() []action {
	return []action{
		{label: "←→", help: "Choose tier"},
		{"tab", "Tab", "All missions", w.missions()},
		w.app.motionKey(),
		{"esc", "Esc", "Tools", homeMsg{}},
	}
}

func (w *world) update(msg tea.Msg) tea.Cmd {
	switch msg := msg.(type) {
	case tea.KeyPressMsg:
		switch msg.String() {
		case "left", "h", "up", "k":
			w.selected = max(w.selected-1, 0)
		case "right", "l", "down", "j":
			w.selected = min(w.selected+1, len(mission.Tiers(w.track))-1)
		case "enter":
			return w.enter
		default:
			return pressed(w.keys(), msg.String())
		}
	}
	return nil
}

// worldLayout says where things are, in rows. The large form copies the
// mockup.
type worldLayout struct {
	art     int  // height
	cards   int  // the first row of the cards
	large   bool // large cards
	lines   bool // one line for each tier instead of cards
	bar     int
	barRows int
	footer  int
}

func (w *world) layout(width, height int) worldLayout {
	n := len(mission.Tiers(w.track))
	var l worldLayout
	switch {
	case width < 76 || height < 20 || th.basic:
		l = worldLayout{lines: true, barRows: 1, footer: height - 1, bar: height - 3}
		l.cards = l.bar - 1 - n
		if height < 11 {
			l.bar, l.cards = height-2, height-2-n
		}
		l.art = artRows(width, l.cards-1)
		if l.art == 0 && l.cards > 2 {
			l.cards = 2
		}
	case height < 36 || width < 106:
		l = worldLayout{barRows: 3, footer: height - 1, bar: height - 4}
		if height >= 28 {
			l.footer, l.bar = height-2, height-6
		}
		l.cards = l.bar - 8
		if height >= 28 {
			l.cards--
		}
		l.art = artRows(2*width, l.cards)
	default:
		l = worldLayout{large: true, barRows: 3, footer: height - 2, bar: height - 6}
		l.cards = l.bar - 12
		l.art = artRows(2*width, l.cards-1)
	}
	return l
}

func (w *world) draw(c *canvas) {
	a, l, m := w.app, w.layout(c.w, c.h), marginFor(c.w)
	xp := a.progress.XP()
	level, left := progress.Level(xp)
	name := mission.TrackName(w.track)
	if l.art > 0 {
		a.art(c, 0, l.art, scene.Night, name, fmt.Sprintf("Level %d", level), fmt.Sprintf("%d XP, %d to level %d", xp, left, level+1))
	} else {
		c.text(m, 0, boldStyle.Render(name))
		c.right(c.w-m, 0, fg(th.amber).Render(fmt.Sprintf("Level %d, %d XP", level, xp)))
	}
	inner, tiers := c.w-2*m, mission.Tiers(w.track)
	gaps := len(tiers) - 1
	gap := 1
	if l.large {
		gap = 4
	}
	cardW := (inner - gap*gaps) / len(tiers)
	for i, t := range tiers {
		if l.lines {
			c.line(m, l.cards+i, inner, t.Name, w.count(t), tierColor(i), fg(th.ink), i == w.selected)
			continue
		}
		w.card(c, i, m+(i*(inner-cardW)+gaps/2)/gaps, l.cards, cardW, l.large)
	}

	label, text := "Next mission", ""
	if n := w.next(); n != nil {
		text = plain(n.ShortTitle())
	} else {
		label = "All missions"
		text = fmt.Sprintf("You've finished every %s mission.", w.tier().Name)
	}
	c.bar(m, l.bar, inner, l.barRows, label, text, "Enter")
	c.footer(m, l.footer, w.keys(), "")
}

func (w *world) count(t mission.Tier) string {
	done := 0
	for n := t.First; n <= t.Last; n++ {
		if w.app.progress.IsDone(mission.ID(w.track, n)) {
			done++
		}
	}
	return fmt.Sprintf("%d/%d", done, t.Last-t.First+1)
}

// tierColor returns the colour of the name of a tier.
func tierColor(i int) color.Color {
	return []color.Color{th.teal, th.blue, th.amber, th.coral}[i%4]
}

// container is a container on a card: its colour and that of its ribs.
type container [2]color.Color

var (
	tealBox  = container{hex("#7fd3bd"), hex("#56a893")}
	blueBox  = container{hex("#5d9fd6"), hex("#4279aa")}
	amberBox = container{hex("#f0b94d"), hex("#c08c2c")}
	coralBox = container{hex("#e98a7b"), hex("#bf6456")}
	burntBox = container{hex("#8b3a34"), hex("#5f2622")}

	flame = newIcon(`
..r...
..rr..
.rror.
rroorr
royyor`)
	smallFlame = newIcon(`
.r..
rror
oyyo`)
	flameColors = map[byte]color.Color{'r': hex("#e5262a"), 'o': hex("#f38b00"), 'y': hex("#ffd36b")}
)

// stacks has the containers of each tier, from the bottom row up. The last
// tier has a fire on its first container of the top row.
var stacks = [][][]container{
	{{tealBox}},
	{{tealBox, blueBox}, {amberBox}},
	{{tealBox, blueBox, amberBox}, {coralBox, tealBox}, {blueBox}},
	{{tealBox, blueBox, amberBox}, {burntBox, tealBox}},
}

// stack draws the containers of a tier around column mid, down to pixel base.
func (w *world) stack(c *canvas, tier, mid, base int, large bool) {
	bw, bh := 4, 2
	if large {
		bw, bh = 7, 4
	}
	for i, row := range stacks[tier] {
		width := len(row)*(bw+1) - 1
		x, y := mid-width/2, base-(i+1)*bh
		for _, box := range row {
			c.px(x, y, bw, bh, box[0])
			for rib := 1; rib < bw-1; rib += 2 {
				if large {
					c.px(x+rib, y+1, 1, 2, box[1])
				} else {
					c.px(x+rib, y+1, 1, 1, box[1])
				}
			}
			if box == burntBox {
				f, fx := smallFlame, x
				if large {
					f, fx = flame, x+1
				}
				if !w.app.settings.AnimationOff && int(w.app.clock/scene.Interval)/3%2 == 1 {
					f = mirrored(f)
				}
				c.pixels(fx, y-len(f), f, func(p byte) color.Color { return flameColors[p] })
			}
			x += bw + 1
		}
	}
}

func mirrored(i icon) icon {
	out := make(icon, len(i))
	for j, row := range i {
		b := []byte(row)
		for k := range b {
			b[k] = row[len(row)-1-k]
		}
		out[j] = string(b)
	}
	return out
}

// card draws the containers, name and counter of a tier. The selected card has
// an amber frame.
func (w *world) card(c *canvas, i, x, top, width int, large bool) {
	first, height, base := 2*top+1, 14, 2*top+10
	if large {
		first, height, base = 2*top, 22, 2*top+14
	}
	if i == w.selected {
		c.px(x, first, width, height, th.amber)
		c.px(x+1, first+1, width-2, height-2, th.lit)
	} else {
		c.px(x, first, width, height, th.panel)
	}
	w.stack(c, i, x+width/2, base, large)
	row := base / 2
	if large {
		row++
	}
	t := mission.Tiers(w.track)[i]
	center := func(y int, style lipgloss.Style, s string) {
		c.text(x+(width-len(s))/2, y, style.Render(s))
	}
	center(row, fg(tierColor(i)).Bold(true), t.Name)
	center(row+1, fg(th.ink), w.count(t))
}

func (w *world) tick() time.Duration {
	l := w.layout(w.app.width, w.app.height)
	if l.lines {
		return w.app.sceneTick(l.art)
	}
	return w.app.sceneTick(max(l.art, 1)) // the fire moves too
}

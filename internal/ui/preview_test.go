package ui

import (
	"fmt"
	"html"
	"image/color"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/charmbracelet/colorprofile"
	uv "github.com/charmbracelet/ultraviolet"

	"deckhand/internal/mission"
	"deckhand/internal/practice"
	"deckhand/internal/progress"
)

// TestPreview writes the screens as HTML pages to the folder in
// DECKHAND_PREVIEW, to look at them in a browser. A cell is 10 by 20 pixels, so
// 128x40 has the size of the mockups.
func TestPreview(t *testing.T) {
	dir := os.Getenv("DECKHAND_PREVIEW")
	if dir == "" {
		t.Skip("set DECKHAND_PREVIEW to a folder to write the screens there")
	}
	t.Cleanup(func() { setTheme(colorprofile.TrueColor) })
	real, err := mission.LoadAll(os.DirFS("../../missions"))
	if err != nil {
		t.Fatal(err)
	}
	// The sample data of the mockups.
	sample := func(a *App, docker, ansible int) {
		a.missions = nil
		for i := 1; i <= mission.Size("docker"); i++ {
			m := *real[0]
			m.Number, m.ID, m.Name, m.XP = i, mission.ID("docker", i), mission.PlannedName("docker", i), mission.TierOf("docker", i).XP
			a.missions = append(a.missions, &m)
		}
		for track, n := range map[string]int{"docker": docker, "ansible": ansible} {
			for i := 1; i <= n; i++ {
				a.progress.Missions[mission.ID(track, i)] = progress.Done{XP: mission.TierOf(track, i).XP}
			}
		}
		a.home.choose()
	}
	fresh := func(a *App) { a.missions = real; a.home.choose() }
	screens := map[string]func(a *App){
		"home":          func(a *App) { sample(a, 1, 0) },
		"home-glow":     func(a *App) { sample(a, 1, 0); a.clock = 700 * time.Millisecond },
		"home-glow2":    func(a *App) { sample(a, 1, 0); a.clock = 1500 * time.Millisecond },
		"home-many":     func(a *App) { sample(a, 14, 0); a.clock = 300 * time.Millisecond },
		"home-later":    func(a *App) { sample(a, 1, 0); a.home.selected, a.clock = 2, 1500*time.Millisecond },
		"home-new":      fresh,
		"world":         func(a *App) { sample(a, 1, 0); a.update(worldMsg{"docker"}) },
		"world-fire":    func(a *App) { sample(a, 16, 0); a.update(worldMsg{"docker"}) },
		"missions":      func(a *App) { sample(a, 6, 0); a.update(listMsg{track: "docker"}) },
		"briefing":      func(a *App) { fresh(a); a.update(briefingMsg{real[0]}) },
		"briefing-long": func(a *App) { fresh(a); a.update(briefingMsg{real[1]}) },
		"launch1":       func(a *App) { fresh(a); a.update(briefingMsg{real[0]}); launchAt(a, real[0], 180) },
		"launch2":       func(a *App) { fresh(a); a.update(briefingMsg{real[0]}); launchAt(a, real[0], 380) },
		"launch3":       func(a *App) { fresh(a); a.update(briefingMsg{real[0]}); launchAt(a, real[0], 620) },
		"preparing": func(a *App) {
			fresh(a)
			p := newPreparing(a, real[0])
			p.started = time.Now().Add(-42 * time.Second)
			for _, l := range []string{"[1/4] FROM docker.io/library/docker:dind", "Downloading 41.9MB of 88.3MB"} {
				p.update(progressMsg{line: l})
			}
			a.clock = 10 * time.Second
			a.show(p)
		},
		"complete": func(a *App) {
			sample(a, 6, 0)
			gained, _ := a.progress.Finish(a.missions[6])
			m := *a.missions[6]
			m.Debrief = fixture(t).Debrief
			c := newComplete(a, &m, a.missions[7], gained, "")
			c.xp = float64(c.final)
			a.show(c)
		},
		"complete-first": func(a *App) {
			fresh(a)
			gained, _ := a.progress.Finish(real[0])
			c := newComplete(a, real[0], real[1], gained, "")
			c.xp = float64(c.final)
			a.show(c)
		},
		"complete-end": func(a *App) {
			fresh(a)
			gained, _ := a.progress.Finish(real[0])
			c := newComplete(a, real[0], real[1], gained, "")
			c.xp, c.offset = float64(c.final), 1000
			a.show(c)
		},
		"no-docker": func(a *App) {
			fresh(a)
			a.update(checkedMsg{&practice.Problem{Title: "Docker isn't running", Text: "Start Docker, wait until it is ready and try again."}})
		},
	}
	for name, open := range screens {
		for _, size := range [][2]int{{128, 40}, {80, 24}, {100, 30}, {140, 40}, {200, 50}, {60, 16}, {40, 10}} {
			for _, p := range []colorprofile.Profile{colorprofile.TrueColor, colorprofile.ANSI256, colorprofile.ANSI, colorprofile.ASCII} {
				file := fmt.Sprintf("%s-%dx%d", name, size[0], size[1])
				if p != colorprofile.TrueColor {
					if size[0] != 80 {
						continue
					}
					file += "-" + strings.ToLower(p.String())
				}
				setTheme(p)
				a, _ := newTestApp(t, &fakeEngine{})
				a.width, a.height = size[0], size[1]
				open(a)
				c := newCanvas(a.width, a.height)
				a.screen.draw(c)
				if err := os.WriteFile(filepath.Join(dir, file+".html"), []byte(page(c, p)), 0o644); err != nil {
					t.Fatal(err)
				}
			}
		}
	}
}

func launchAt(a *App, m *mission.Mission, ms int) {
	p := newPreparing(a, m)
	p.started = time.Now().Add(-time.Duration(ms) * time.Millisecond)
	a.show(p)
}

func page(c *canvas, p colorprofile.Profile) string {
	hex := func(col color.Color, none string) string {
		if col == nil {
			return none
		}
		if col = p.Convert(col); col == nil {
			return none
		}
		r, g, b, _ := col.RGBA()
		return fmt.Sprintf("#%02x%02x%02x", r>>8, g>>8, b>>8)
	}
	var b strings.Builder
	b.WriteString(`<!doctype html><meta charset="utf-8"><link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;700&display=block"><style>body{margin:0;background:#000}i{position:absolute;width:10px;height:20px;font:400 16px/20px "IBM Plex Mono",Consolas,"Cascadia Mono",monospace;text-align:center;white-space:pre}</style>`)
	for y := range c.h {
		for x := range c.w {
			cell := c.CellAt(x, y)
			front, back := hex(cell.Style.Fg, "#ccc"), hex(cell.Style.Bg, "#000")
			if cell.Style.Attrs&uv.AttrReverse != 0 {
				front, back = back, front
			}
			style, text := "background:"+back, ""
			switch cell.Content {
			case "▀":
				style = fmt.Sprintf("background:linear-gradient(%s 50%%,%s 50%%)", front, back)
			case "▄":
				style = fmt.Sprintf("background:linear-gradient(%s 50%%,%s 50%%)", back, front)
			case "▌":
				style = fmt.Sprintf("background:linear-gradient(90deg,%s 50%%,%s 50%%)", front, back)
			case "▐":
				style = fmt.Sprintf("background:linear-gradient(90deg,%s 50%%,%s 50%%)", back, front)
			case "█":
				style = "background:" + front
			case " ", "":
			default:
				text = html.EscapeString(cell.Content)
				style += ";color:" + front
				if cell.Style.Attrs&uv.AttrBold != 0 {
					style += ";font-weight:700"
				}
			}
			fmt.Fprintf(&b, `<i style="left:%dpx;top:%dpx;%s">%s</i>`, 10*x, 20*y, style, text)
		}
	}
	return b.String()
}

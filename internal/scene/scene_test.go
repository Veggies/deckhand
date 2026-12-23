package scene

import (
	"fmt"
	"image"
	"image/color"
	"image/png"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"testing"

	"github.com/charmbracelet/x/ansi"
)

// decode reads the output of Render back into pixels, two for each character.
// It fails the test for anything that is not a half block, a space or a colour.
func decode(t testing.TB, s string, width, height int) []rgb {
	t.Helper()
	lines := strings.Split(s, "\n")
	if len(lines) != height {
		t.Fatalf("%dx%d: %d rows", width, height, len(lines))
	}
	px := make([]rgb, width*height*2)
	for row, line := range lines {
		if !strings.HasSuffix(line, "\x1b[m") {
			t.Fatalf("%dx%d row %d: colours are not reset", width, height, row)
		}
		fg, bg := none, none
		col := 0
		for len(line) > 0 {
			if strings.HasPrefix(line, "\x1b[") {
				end := strings.IndexByte(line, 'm')
				f := strings.Split(line[2:end], ";")
				line = line[end+1:]
				if len(f) == 1 {
					fg, bg = none, none
					continue
				}
				for ; len(f) >= 5; f = f[5:] {
					var v rgb
					for _, n := range f[2:5] {
						i, err := strconv.Atoi(n)
						if err != nil || i > 255 {
							t.Fatalf("bad colour %q", f)
						}
						v = v<<8 | rgb(i)
					}
					if f[0] == "38" {
						fg = v
					} else {
						bg = v
					}
				}
				continue
			}
			var top, bottom rgb
			switch {
			case line[0] == ' ':
				top, bottom = bg, bg
				line = line[1:]
			case strings.HasPrefix(line, "▀"):
				top, bottom = fg, bg
				line = line[len("▀"):]
			case strings.HasPrefix(line, "▄"):
				top, bottom = bg, fg
				line = line[len("▄"):]
			default:
				t.Fatalf("%dx%d row %d: unexpected %q", width, height, row, line[0])
			}
			if col >= width || top == none || bottom == none {
				t.Fatalf("%dx%d row %d col %d: too wide, or no colour", width, height, row, col)
			}
			px[row*2*width+col], px[(row*2+1)*width+col] = top, bottom
			col++
		}
		if col != width {
			t.Fatalf("%dx%d row %d: %d columns", width, height, row, col)
		}
	}
	return px
}

func TestEverySizeIsExact(t *testing.T) {
	for w := 1; w <= 260; w++ {
		for h := 1; h <= 34; h++ {
			for _, kind := range []Kind{Night, Sunrise} {
				decode(t, Render(kind, w, h, w*h), w, h)
			}
		}
	}
	if Render(Night, 0, 5, 0) != "" || Render(Night, 5, 0, 0) != "" {
		t.Error("an empty size must give an empty string")
	}
}

func TestSameArgumentsGiveSameResult(t *testing.T) {
	for _, frame := range []int{0, 1, 77, 100000} {
		if Render(Night, 120, 21, frame) != Render(Night, 120, 21, frame) {
			t.Errorf("frame %d differs", frame)
		}
	}
}

// Frame 0 is all that players see with animation off. Every part must be in it.
func TestFrameZeroIsComplete(t *testing.T) {
	parts := map[string]rgb{
		"body": body, "body under water": deepBody, "jaw": jaw, "eye": eye, "pupil": pupil, "container": boxLight,
	}
	for w := 40; w <= 250; w += 3 {
		for h := 8; h <= 30; h++ {
			for _, kind := range []Kind{Night, Sunrise} {
				seen := map[rgb]bool{}
				for _, v := range decode(t, Render(kind, w, h, 0), w, h) {
					seen[v] = true
				}
				for name, v := range parts {
					if !seen[v] {
						t.Errorf("kind %d %dx%d: no %s", kind, w, h, name)
					}
				}
				light := moonLight
				if kind == Sunrise {
					light = sunLight
				}
				if !seen[light] {
					t.Errorf("kind %d %dx%d: no moon or sun", kind, w, h)
				}
			}
		}
	}
}

// The whole whale must fit, also at the lowest point of its bobbing. The app
// shows no art with less than 8 rows.
func TestWhaleFits(t *testing.T) {
	for _, m := range []*model{large, medium, small} {
		for _, row := range m.rows {
			if len(row) != m.width() || strings.Trim(row, ".asjoekcd") != "" {
				t.Errorf("bad row %q", row)
			}
		}
	}
	for w := 40; w <= 250; w++ {
		for h := 8; h <= 40; h++ {
			l := newLayout(w, h*2)
			if l.x < 0 || l.x+l.whaleW > w || l.y < 0 || l.y+l.model.height()+1 > 2*h {
				t.Errorf("%dx%d: whale at %d,%d is %d wide", w, h, l.x, l.y, l.whaleW)
			}
		}
	}
}

// Calm means that few characters change from one frame to the next.
func TestFramesChangeLittle(t *testing.T) {
	const w, h = 128, 21
	last := decode(t, Render(Night, w, h, 0), w, h)
	for f := 1; f < 300; f++ {
		px := decode(t, Render(Night, w, h, f), w, h)
		n := 0
		for i := range px {
			if px[i] != last[i] {
				n++
			}
		}
		if n > len(px)*15/100 {
			t.Errorf("frame %d changes %d of %d pixels", f, n, len(px))
		}
		last = px
	}
}

func BenchmarkRender(b *testing.B) {
	for _, kind := range []Kind{Night, Sunrise} {
		b.Run(fmt.Sprintf("%d/250x30", kind), func(b *testing.B) {
			b.ReportAllocs()
			n := 0
			for i := 0; b.Loop(); i++ {
				n = len(Render(kind, 250, 30, i))
			}
			b.ReportMetric(float64(n), "bytes/frame")
		})
	}
}

// TestPreview saves PNGs for a look by eye. It runs only when SCENE_PNG names a folder:
//
//	SCENE_PNG=C:/temp/scene SCENE_SIZES=128x21,80x10 SCENE_FRAMES=0,20 go test ./internal/scene -run Preview
//
// SCENE_COLORS=256 or 16 shows what a weaker terminal gets.
func TestPreview(t *testing.T) {
	dir := os.Getenv("SCENE_PNG")
	if dir == "" {
		t.Skip("SCENE_PNG is not set")
	}
	list := func(name, def string) []string {
		if v := os.Getenv(name); v != "" {
			def = v
		}
		return strings.Split(def, ",")
	}
	colors := os.Getenv("SCENE_COLORS")
	for _, size := range list("SCENE_SIZES", "200x26,128x21,100x16,80x10,50x7") {
		var w, h int
		fmt.Sscanf(size, "%dx%d", &w, &h)
		for _, fs := range list("SCENE_FRAMES", "0,25") {
			f, _ := strconv.Atoi(fs)
			for kind, name := range []string{"night", "sunrise"} {
				px := decode(t, Render(Kind(kind), w, h, f), w, h)
				zoom := max(4, min(12, 1280/w))
				img := image.NewRGBA(image.Rect(0, 0, w*zoom, h*2*zoom))
				for y := range h * 2 * zoom {
					for x := range w * zoom {
						v := px[y/zoom*w+x/zoom]
						var c color.Color = color.RGBA{uint8(v >> 16), uint8(v >> 8), uint8(v), 255}
						switch colors {
						case "256":
							c = ansi.Convert256(c)
						case "16":
							c = ansi.Convert16(c)
						}
						img.Set(x, y, c)
					}
				}
				file := fmt.Sprintf("%s-%s-f%d", name, size, f)
				if colors != "" {
					file += "-" + colors + "colors"
				}
				out, err := os.Create(filepath.Join(dir, file+".png"))
				if err != nil {
					t.Fatal(err)
				}
				if err := png.Encode(out, img); err != nil {
					t.Fatal(err)
				}
				out.Close()
			}
		}
	}
}

package ui

import (
	"strings"
	"testing"
)

func TestIcons(t *testing.T) {
	for _, size := range []struct {
		icons         map[string]icon
		width, height int
	}{{largeIcons, 16, 12}, {smallIcons, 11, 8}} {
		for _, tool := range tools {
			track := tool.track
			i := size.icons[track]
			if len(i) == 0 || len(i) > size.height || i.width() > size.width {
				t.Fatalf("%s: the icon is missing or too large", track)
			}
			for _, row := range i {
				if len(row) != i.width() {
					t.Errorf("%s: row %q has a different width", track, row)
				}
				for _, p := range []byte(row) {
					if _, ok := iconColors[p]; !ok && p != '.' {
						t.Errorf("%s: %q has no color", track, p)
					}
				}
			}
		}
	}
}

func TestSigns(t *testing.T) {
	for _, word := range append(signWords[:], "PRESS ENTER TO PLAY", "COMING SOON", "0123456789/") {
		for _, r := range word {
			for height, font := range map[int]map[rune]icon{7: bigLetters, 5: smallLetters} {
				if len(font[r]) != height {
					t.Errorf("the sign with %d rows has no letter %c", height, r)
				}
			}
		}
	}
	for _, tool := range tools {
		if !tool.ready {
			continue
		}
		for _, r := range strings.ToUpper(tool.track) {
			if smallLetters[r] == nil {
				t.Errorf("%s: no letter %c", tool.track, r)
			}
		}
	}
	if strings.Join(signWords[:], "") != strings.ToUpper(appName) {
		t.Error("the sign has a different name than the app")
	}
}

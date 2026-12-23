package ui

import (
	"image/color"

	"charm.land/lipgloss/v2"
	"github.com/charmbracelet/colorprofile"
)

// theme holds the colours.
type theme struct {
	bg       color.Color // behind everything
	panel    color.Color // header, cards and rows
	ink      color.Color // text
	muted    color.Color // keys, finished missions
	faint    color.Color // missions that are not ready
	ring     color.Color // borders and empty marks
	selected color.Color // the selected tab
	lit      color.Color // the selected card, inside its frame
	dark     color.Color // text on selected and amber
	amber    color.Color
	teal     color.Color
	blue     color.Color
	coral    color.Color

	basic bool // 16 colours or fewer: no art, and panels look like the background
	few   bool // 256 colours: dark blues need a grey instead
	mono  bool // no colours at all: reverse marks the selection
}

// The current theme and the text styles made from it.
var (
	th theme

	headingStyle, codeStyle, mutedStyle, boldStyle lipgloss.Style
)

func init() { setTheme(colorprofile.TrueColor) }

// setTheme chooses the colours for what the terminal can show.
func setTheme(p colorprofile.Profile) {
	c := lipgloss.Color
	th = theme{
		bg: c("#0a222b"), panel: c("#0f303b"), ink: c("#f4e8cd"), muted: c("#9dbcc0"),
		faint: c("#6f9299"), ring: c("#4f7982"), selected: c("#f4e8cd"), dark: c("#16262b"),
		lit:   c("#17434f"),
		amber: c("#f0b94d"), teal: c("#7fd3bd"), blue: c("#5d9fd6"), coral: c("#e98a7b"),
	}
	if p == colorprofile.ANSI256 { // the nearest colours are pink and a strong teal
		th.ink, th.selected, th.panel, th.lit = c("230"), c("230"), c("236"), c("238")
		th.few = true
	}
	if p != colorprofile.TrueColor && p != colorprofile.ANSI256 {
		th = theme{
			bg: lipgloss.Black, panel: lipgloss.Black, ink: lipgloss.BrightWhite, muted: lipgloss.White,
			faint: lipgloss.White, ring: lipgloss.BrightBlack, selected: lipgloss.White, dark: lipgloss.Black,
			lit:   lipgloss.Black,
			amber: lipgloss.BrightYellow, teal: lipgloss.BrightCyan, blue: lipgloss.BrightBlue, coral: lipgloss.BrightRed,
			basic: true, mono: p != colorprofile.ANSI,
		}
	}
	headingStyle = fg(th.amber).Bold(true)
	codeStyle = fg(th.teal)
	mutedStyle = fg(th.muted)
	boldStyle = fg(th.ink).Bold(true)
}

func fg(c color.Color) lipgloss.Style { return lipgloss.NewStyle().Foreground(c) }

// track returns the colour of a track.
func (t *theme) track(track string) color.Color {
	switch track {
	case "docker":
		return t.teal
	case "podman":
		return t.blue
	case "ansible":
		return t.amber
	case "chef":
		return t.coral
	}
	return t.ink
}

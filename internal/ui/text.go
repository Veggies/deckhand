package ui

import (
	"regexp"
	"strings"

	"charm.land/lipgloss/v2"
	"github.com/charmbracelet/x/ansi"

	"deckhand/internal/mission"
)

// hyphen stands in for "-" while wrapping. Without it, lines would break
// inside names and options such as data-net and --name.
const hyphen = "\ue000"

// wrap measures the visible width, so styles in s do not count.
func wrap(s string, width int) string {
	s = strings.ReplaceAll(s, "-", hyphen)
	s = lipgloss.Wrap(s, max(width, 1), "")
	return strings.ReplaceAll(s, hyphen, "-")
}

var codeSpan = regexp.MustCompile("`[^`]+`")

// inline styles the `code` in s and hides the backticks.
func inline(s string) string {
	return codeSpan.ReplaceAllStringFunc(s, func(c string) string {
		return codeStyle.Render(strings.Trim(c, "`"))
	})
}

// plain hides the backticks around `code` without styling it.
func plain(s string) string {
	return codeSpan.ReplaceAllStringFunc(s, func(c string) string { return strings.Trim(c, "`") })
}

var listLine = regexp.MustCompile(`^(-|\d+\.) `)

// prose joins the lines of each paragraph and wraps them again. Empty lines
// separate paragraphs. List items and indented lines stay on their own line.
func prose(s string, width int) string {
	var out []string
	paragraph := ""
	flush := func() {
		if paragraph != "" {
			if item, ok := strings.CutPrefix(paragraph, "- "); ok {
				out = append(out, hang("- ", wrap(inline(item), width-2)))
			} else {
				out = append(out, wrap(inline(paragraph), width))
			}
			paragraph = ""
		}
	}
	for line := range strings.SplitSeq(strings.TrimSpace(s), "\n") {
		line = strings.TrimRight(line, " \t\r")
		switch {
		case line == "":
			flush()
			out = append(out, "")
		case strings.HasPrefix(line, "    "):
			flush()
			out = append(out, command(line, width))
		case listLine.MatchString(line):
			flush()
			paragraph = line
		case paragraph == "":
			paragraph = line
		default:
			paragraph += " " + strings.TrimSpace(line)
		}
	}
	flush()
	return strings.Join(out, "\n")
}

// hang puts first before the first line of s and indents the other lines.
func hang(first, s string) string {
	return first + strings.ReplaceAll(s, "\n", "\n"+strings.Repeat(" ", lipgloss.Width(first)))
}

func bullets(items []string, width int) string {
	lines := make([]string, len(items))
	for i, item := range items {
		lines[i] = hang("- ", prose(item, width-2))
	}
	return strings.Join(lines, "\n")
}

// command shows a command. Lines that continue a wrapped line are indented.
// Backticks around the whole command are hidden. Others are shell syntax.
func command(s string, width int) string {
	if codeSpan.FindString(s) == s {
		s = plain(s)
	}
	var out []string
	for line := range strings.SplitSeq(s, "\n") {
		text := strings.TrimLeft(line, " ")
		indent := strings.Repeat(" ", min(len(line)-len(text), width/2))
		wrapped := wrap(codeStyle.Render(text), width-len(indent)-2)
		out = append(out, indent+strings.ReplaceAll(wrapped, "\n", "\n"+indent+"  "))
	}
	return strings.Join(out, "\n")
}

// partsTable explains a command part by part.
func partsTable(parts [][]string, width int) string {
	const left, right = "Part", "What it does"
	partWidth := len(left)
	for _, p := range parts {
		partWidth = max(partWidth, lipgloss.Width(plain(p[0])))
	}
	partWidth = max(min(partWidth, (width-3)*45/100), 1)
	textWidth := max(width-3-partWidth, 1)

	pad := lipgloss.NewStyle().Width(partWidth)
	line := mutedStyle.Render(" │ ")
	rows := []string{
		pad.Render(boldStyle.Render(left)) + line + boldStyle.Render(right),
		mutedStyle.Render(strings.Repeat("─", partWidth+1) + "┼" + strings.Repeat("─", textWidth+1)),
	}
	for _, p := range parts {
		a := strings.Split(wrap(part(p[0]), partWidth), "\n")
		b := strings.Split(prose(p[1], textWidth), "\n")
		for i := range max(len(a), len(b)) {
			var l, r string
			if i < len(a) {
				l = a[i]
			}
			if i < len(b) {
				r = b[i]
			}
			rows = append(rows, pad.Render(l)+line+r)
		}
	}
	return strings.Join(rows, "\n")
}

// part styles a command part. Authors can leave out the backticks when all of
// it is code.
func part(s string) string {
	if codeSpan.MatchString(s) {
		return inline(s)
	}
	return codeStyle.Render(s)
}

// fixText shows every fix command with its table.
func fixText(m *mission.Mission, width int) string {
	var blocks []string
	for _, f := range m.Debrief.Fix {
		blocks = append(blocks, command(f.Command, width))
		// Only new options get a table.
		if len(f.Parts) > 0 {
			blocks = append(blocks, partsTable(f.Parts, min(width, readable)))
		}
	}
	if m.Debrief.Note != "" {
		blocks = append(blocks, prose(m.Debrief.Note, width))
	}
	return strings.Join(blocks, "\n\n")
}

// columns puts texts next to each other. Each text is already wrapped to its
// width.
func columns(widths []int, texts ...string) string {
	var rows []string
	x := 0
	for i, t := range texts {
		for j, line := range strings.Split(t, "\n") {
			if j == len(rows) {
				rows = append(rows, "")
			}
			rows[j] += strings.Repeat(" ", x-lipgloss.Width(rows[j])) + line
		}
		x += widths[i] + columnGap
	}
	return strings.Join(rows, "\n")
}

// output shows lines a command printed, cut to the width.
func output(s string, width int) string {
	lines := strings.Split(s, "\n")
	for i, l := range lines {
		lines[i] = mutedStyle.Render(ansi.Truncate(l, width, "…"))
	}
	return strings.Join(lines, "\n")
}

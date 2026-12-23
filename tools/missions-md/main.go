// missions-md writes all missions of a course to one Markdown file for reading,
// and warns about wording that .claude/skills/write-mission rules out.
//
// Usage: go run ./tools/missions-md docker
package main

import (
	"fmt"
	"os"
	"regexp"
	"sort"
	"strings"

	"deckhand/internal/mission"
)

var avoid = regexp.MustCompile(`(?i)—|–|\b(delve|tapestry|robust|seamless|leverage|landscape|elevate|unlock|game-changer|crucial|testament|furthermore|additionally|moreover|ultimately|may|might|it depends|your team|teammate|coworker|this server|the server|loopback|sed -i)\b|which is why|and that's (why|what|fine|it)|that's (not enough|good news|expected|no coincidence|it\.)|good news|order matters|let alone|the whole time|in the first place`)

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "usage: go run ./tools/missions-md <track>")
		os.Exit(2)
	}
	if err := run(os.Args[1]); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func run(track string) error {
	all, err := mission.LoadAll(os.DirFS("missions"))
	if err != nil {
		return err
	}
	var missions []*mission.Mission
	for _, m := range all {
		if m.Track == track {
			missions = append(missions, m)
		}
	}
	if len(missions) == 0 {
		return fmt.Errorf("no missions in missions/%s", track)
	}
	sort.Slice(missions, func(i, j int) bool { return missions[i].Number < missions[j].Number })

	out := strings.ToUpper(track) + "-MISSIONS.md"
	var w strings.Builder
	p := func(f string, a ...any) { fmt.Fprintf(&w, f+"\n", a...) }
	t := strings.TrimSpace
	p("# %s missions\n\nThe text of all %d missions in the order you see it in the game. The hints, guide and fix give away the answers.\n", mission.TrackName(track), len(missions))
	for _, m := range missions {
		start := w.Len()
		p("## %d. %s\n\n%s\n\n**Goals**\n", m.Number, m.Name, t(m.Briefing))
		for _, g := range m.Goals {
			p("- %s", t(g))
		}
		p("\n**Hints**\n")
		for i, h := range m.Hints {
			p("%d. %s", i+1, strings.ReplaceAll(t(h), "\n", "\n   "))
		}
		p("\n**Guide**\n")
		for i, h := range m.Guide {
			p("%d. %s", i+1, strings.ReplaceAll(t(h), "\n", "\n   "))
		}
		p("\n### After you finish mission %d\n\n**The issue**\n\n%s\n\n**The fix**\n", m.Number, t(m.Debrief.Issue))
		for _, x := range m.Debrief.Fix {
			p("```\n%s\n```\n", t(x.Command))
			if len(x.Parts) == 0 {
				continue
			}
			p("| Part | What it does |\n|---|---|")
			for _, r := range x.Parts {
				p("| %s |", strings.ReplaceAll(strings.Join(r, "\x00"), "|", "\\|"))
			}
			p("")
		}
		if m.Debrief.Note != "" {
			p("**Note**\n\n%s\n", t(m.Debrief.Note))
		}
		if m.Debrief.Seen != "" {
			p("**Where it happens**\n\n%s\n", t(m.Debrief.Seen))
		}
		p("**Question:** %s\n\n**Answer:** %s\n\n**You practiced**\n", t(m.Debrief.Question), t(m.Debrief.Answer))
		for _, g := range m.Practise {
			p("- %s", t(g))
		}
		p("\n---\n")
		for line := range strings.SplitSeq(w.String()[start:], "\n") {
			if found := avoid.FindString(line); found != "" {
				fmt.Printf("mission %d, %q: %s\n", m.Number, found, line)
			}
		}
	}
	text := strings.ReplaceAll(w.String(), "\x00", " | ")
	if err := os.WriteFile(out, []byte(text), 0o644); err != nil {
		return err
	}
	fmt.Printf("%d missions written to %s\n", len(missions), out)
	return nil
}

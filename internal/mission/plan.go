package mission

import "fmt"

// Tier is a group of missions with the same XP.
type Tier struct {
	Name        string
	First, Last int
	XP          int
}

var tiers = []Tier{
	{"Basics", 1, 5, 100},
	{"Building", 6, 10, 150},
	{"Real use", 11, 15, 200},
	{"Troubleshooting", 16, 20, 300},
}

// comboTiers give more XP from the start, because the player already knows
// both tools.
var comboTiers = []Tier{
	{"Working together", 1, 5, 200},
	{"Troubleshooting", 6, 10, 300},
}

// Tiers returns the tiers of a track in order.
func Tiers(track string) []Tier {
	if track == Combo {
		return comboTiers
	}
	return tiers
}

// Size returns the number of missions in a track.
func Size(track string) int {
	t := Tiers(track)
	return t[len(t)-1].Last
}

// TierOf returns the tier of a mission.
func TierOf(track string, number int) Tier {
	all := Tiers(track)
	for _, t := range all {
		if number <= t.Last {
			return t
		}
	}
	return all[len(all)-1]
}

// ID returns for example "docker-07".
func ID(track string, number int) string { return fmt.Sprintf("%s-%02d", track, number) }

// planned holds the approved names of missions, including those that do not
// exist yet. Only the Docker names are approved.
var planned = map[string][]string{
	"docker": {
		`"Hello, container!"`,
		"Check the logs",
		"Get a shell",
		"Port 80 is taken",
		"40 dead containers",
		"Write a Dockerfile",
		"The API can't find the database",
		"Where did my data go?",
		"This build takes 11 minutes",
		"Works on my machine",
		"One command to start it all",
		"The app starts before the database",
		"The 2 GB hello world",
		"Stop running as root",
		"Deploy on a Friday",
		"It restarts every 8 seconds",
		"Exit code 137",
		"Connection refused",
		"No space left on device",
		"Everything is down",
	},
}

// PlannedName returns the approved name of a mission, or "" if it has none.
func PlannedName(track string, number int) string {
	if names := planned[track]; number >= 1 && number <= len(names) {
		return names[number-1]
	}
	return ""
}

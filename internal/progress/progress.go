// Package progress keeps the finished missions and works out XP and levels.
package progress

import (
	"errors"
	"fmt"
	"maps"
	"time"

	"deckhand/internal/mission"
	"deckhand/internal/store"
)

// LevelXP is the XP each level takes.
const LevelXP = 500

// ComboMissions is how many missions the player must finish in each tool to
// open Combo.
const ComboMissions = 10

const version = 1

// Done is a finished mission.
type Done struct {
	XP int       `json:"xp"`
	At time.Time `json:"at"`
}

type file struct {
	Version   int             `json:"version"`
	LastTrack string          `json:"lastTrack"`
	Missions  map[string]Done `json:"missions"`
}

func (f *file) check() error {
	if f.Version < 1 {
		return errors.New("the version is missing")
	}
	for id, d := range f.Missions {
		if d.XP < 0 {
			return fmt.Errorf("%s has negative XP", id)
		}
	}
	return nil
}

// Progress is what the player has finished.
type Progress struct {
	file
	path string // empty when progress cannot be saved
}

// Load reads path. The returned progress can always be used. An empty path
// gives progress that is not saved.
func Load(path string) (*Progress, error) {
	p := &Progress{file: file{Version: version, Missions: map[string]Done{}}}
	if path == "" {
		return p, nil
	}
	f := file{Version: version, Missions: nil}
	if err := store.Read(path, &f, f.check); err != nil {
		var damaged *store.Damaged
		if errors.As(err, &damaged) {
			p.path = path
		}
		return p, err
	}
	if f.Version > version {
		return p, fmt.Errorf("%s was written by a newer version of Deckhand", path)
	}
	p.path = path
	p.LastTrack = f.LastTrack
	maps.Copy(p.Missions, f.Missions)
	return p, nil
}

// Finish records that the player passed m and returns the XP it gave. A
// mission that was finished before gives none. The result counts until Deckhand
// closes, even when saving fails.
func (p *Progress) Finish(m *mission.Mission) (gained int, err error) {
	if !p.IsDone(m.ID) {
		gained = m.XP
		p.Missions[m.ID] = Done{XP: m.XP, At: time.Now().UTC().Truncate(time.Second)}
	}
	p.LastTrack = m.Track
	return gained, p.save()
}

func (p *Progress) save() error {
	if p.path == "" {
		return nil
	}
	// Another Deckhand can have saved missions since this one started.
	saved, err := Load(p.path)
	var damaged *store.Damaged
	if err != nil && !errors.As(err, &damaged) {
		return err
	}
	for id, d := range saved.Missions {
		if !p.IsDone(id) {
			p.Missions[id] = d
		}
	}
	return store.Write(p.path, p.file)
}

// IsDone reports whether the mission is finished.
func (p *Progress) IsDone(id string) bool {
	_, ok := p.Missions[id]
	return ok
}

// Count returns how many missions of a track are finished.
func (p *Progress) Count(track string) int {
	n := 0
	for i := 1; i <= mission.Size(track); i++ {
		if p.IsDone(mission.ID(track, i)) {
			n++
		}
	}
	return n
}

// ComboOpen reports whether the Combo track is open.
func (p *Progress) ComboOpen() bool {
	for _, t := range mission.Tracks {
		if p.Count(t) < ComboMissions {
			return false
		}
	}
	return true
}

// XP returns the total.
func (p *Progress) XP() int {
	xp := 0
	for _, d := range p.Missions {
		xp += d.XP
	}
	return xp
}

// Level returns the level that xp gives and the XP that is left to the next.
func Level(xp int) (level, left int) {
	return 1 + xp/LevelXP, LevelXP - xp%LevelXP
}

// Next returns the mission to play after m, or the first one in track when m
// is nil: an unfinished mission, first from the rest of the track, then from
// the start of the track, then from the other tracks. It returns nil when none
// is left.
func (p *Progress) Next(missions []*mission.Mission, track string, m *mission.Mission) *mission.Mission {
	after := 0
	if m != nil {
		track, after = m.Track, m.Number
	}
	var early, other *mission.Mission
	for _, c := range missions {
		switch {
		case p.IsDone(c.ID) || (m != nil && c.ID == m.ID):
		case c.Track == track && c.Number > after:
			return c
		case c.Track == track && early == nil:
			early = c
		case c.Track != track && other == nil:
			other = c
		}
	}
	if early != nil {
		return early
	}
	return other
}

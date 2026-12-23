// Package settings keeps the player's choices.
package settings

import (
	"errors"

	"deckhand/internal/store"
)

// Settings are the saved choices. New fields must work with their zero value,
// because older files do not contain them.
type Settings struct {
	HideMission  bool `json:"hideMission"`
	AnimationOff bool `json:"animationOff"`

	path string // empty when the settings cannot be saved
}

// Load reads path. The returned settings can always be used. An empty path
// gives settings that are not saved.
func Load(path string) (*Settings, error) {
	s := &Settings{}
	if path == "" {
		return s, nil
	}
	err := store.Read(path, s, nil)
	if err != nil {
		s = &Settings{}
		var damaged *store.Damaged
		if !errors.As(err, &damaged) {
			return s, err
		}
	}
	s.path = path
	return s, err
}

// Save writes the settings.
func (s *Settings) Save() error {
	if s.path == "" {
		return nil
	}
	return store.Write(s.path, s)
}

// Path returns where the settings are saved, or "" if they are not.
func (s *Settings) Path() string { return s.path }

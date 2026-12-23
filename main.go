// Deckhand is a terminal game that teaches Docker and Ansible.
package main

import (
	"errors"
	"fmt"
	"io/fs"
	"os"
	"strings"

	tea "charm.land/bubbletea/v2"

	"deckhand/internal/mission"
	"deckhand/internal/practice"
	"deckhand/internal/progress"
	"deckhand/internal/settings"
	"deckhand/internal/store"
	"deckhand/internal/ui"
)

// version is set by the release build with -ldflags "-X main.version=1.2.3".
var version = "dev"

const usage = `Usage:
  deckhand                 Open Deckhand
  deckhand play docker-01  Start a mission directly
  deckhand version         Show the version
  deckhand help            Show this text
`

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func run(args []string) error {
	switch {
	case len(args) == 0:
		return play("")
	case len(args) == 1 && (args[0] == "version" || args[0] == "--version"):
		fmt.Println("deckhand " + version)
		return nil
	case len(args) == 1 && (args[0] == "help" || args[0] == "--help" || args[0] == "-h"):
		fmt.Print(usage)
		return nil
	case len(args) == 2 && args[0] == "play":
		return play(args[1])
	}
	return errors.New("Deckhand doesn't know that command.\n\n" + strings.TrimSpace(usage))
}

func sub(dir string) fs.FS {
	f, err := fs.Sub(embedded, dir)
	if err != nil {
		panic(err) // only for an invalid name
	}
	return f
}

func play(id string) (err error) {
	missions, loadErr := mission.LoadAll(sub("missions"))
	var start *mission.Mission
	if id != "" {
		if start, err = find(missions, id); err != nil {
			return errors.Join(err, loadErr)
		}
	}

	var notices []string
	note := func(format string, args ...any) { notices = append(notices, fmt.Sprintf(format, args...)) }
	if loadErr != nil {
		note("Some missions are missing because their files have errors:\n\n%v", loadErr)
	}
	// path returns "" when there is no config folder, and then nothing is saved.
	path := func(name string) string {
		p, err := store.Path(name)
		if err != nil {
			note("Deckhand can't save %s because it couldn't find a config folder: %v", name, err)
		}
		return p
	}
	var damaged *store.Damaged
	set, err := settings.Load(path("settings.json"))
	if errors.As(err, &damaged) {
		note("Your settings file was damaged so you're back on the default settings. The damaged file is now %s.", damaged.Kept)
	} else if err != nil {
		note("Deckhand couldn't read your settings. It's using the defaults and won't save changes: %v", err)
	}
	prog, err := progress.Load(path("progress.json"))
	if errors.As(err, &damaged) {
		note("Your progress file was damaged so your XP is back to 0. The damaged file is now %s.", damaged.Kept)
	} else if err != nil {
		note("Deckhand couldn't read your progress. It won't save new progress either: %v", err)
	}

	engine := practice.New(sub("images"), sub("runtime"))
	app := ui.New(ui.Config{Engine: engine, Settings: set, Progress: prog, Missions: missions, Start: start, Notices: notices})
	defer func() {
		app.Stop()
		err = errors.Join(err, engine.Close())
	}()
	_, err = tea.NewProgram(app).Run()
	if errors.Is(err, tea.ErrInterrupted) {
		err = nil
	}
	return err
}

func find(missions []*mission.Mission, id string) (*mission.Mission, error) {
	var ids []string
	for _, m := range missions {
		if m.ID == strings.ToLower(id) {
			return m, nil
		}
		ids = append(ids, m.ID)
	}
	return nil, fmt.Errorf("There is no mission %q. The missions are: %s.", id, strings.Join(ids, ", "))
}

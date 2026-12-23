// Package mission loads missions from mission.yaml, checks them and converts
// them to the mission.json that the practice container reads.
package mission

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"path"
	"regexp"
	"slices"
	"strings"

	"go.yaml.in/yaml/v3"
)

// Combo is the track that uses several tools. It is not in Tracks.
const Combo = "combo"

// Tracks lists the tracks in the order the player sees them.
var Tracks = []string{"docker", "ansible"}

// Mission is one mission.yaml file. The JSON names match the YAML names.
type Mission struct {
	ID       string   `yaml:"id" json:"id"`
	Track    string   `yaml:"track" json:"track"`
	Number   int      `yaml:"number" json:"number"`
	Name     string   `yaml:"name" json:"name"`
	XP       int      `yaml:"xp" json:"xp"`
	User     string   `yaml:"user" json:"user"`
	Briefing string   `yaml:"briefing" json:"briefing"`
	Goals    []string `yaml:"goals" json:"goals"`
	Practise []string `yaml:"practise" json:"practise"`
	Hints    []string `yaml:"hints" json:"hints"`
	Guide    []string `yaml:"guide" json:"guide"`
	Solution []string `yaml:"solution" json:"solution"`
	Debrief  Debrief  `yaml:"debrief" json:"debrief"`

	// Files holds the mission folder.
	Files fs.FS `yaml:"-" json:"-"`
}

// Debrief is the text the player reads after passing.
type Debrief struct {
	Issue    string `yaml:"issue" json:"issue"`
	Fix      []Fix  `yaml:"fix" json:"fix"`
	Note     string `yaml:"note" json:"note"`
	Seen     string `yaml:"seen" json:"seen"`
	Question string `yaml:"question" json:"question"`
	Answer   string `yaml:"answer" json:"answer"`
}

// Fix is one command and the table that explains it. Each part is a pair:
// the part of the command, and what it does.
type Fix struct {
	Command string     `yaml:"command" json:"command"`
	Parts   [][]string `yaml:"parts" json:"parts"`
}

// TrackName returns the track's name as the player sees it.
func TrackName(track string) string {
	if track == "" {
		return ""
	}
	return strings.ToUpper(track[:1]) + track[1:]
}

// Title returns for example "Docker Mission #7: Exit code 137".
func (m *Mission) Title() string {
	return fmt.Sprintf("%s Mission #%d: %s", TrackName(m.Track), m.Number, m.Name)
}

// ShortTitle returns for example "Docker 7, Exit code 137".
func (m *Mission) ShortTitle() string {
	return fmt.Sprintf("%s %d, %s", TrackName(m.Track), m.Number, m.Name)
}

// JSON returns the content of mission.json.
func (m *Mission) JSON() ([]byte, error) {
	var b bytes.Buffer
	enc := json.NewEncoder(&b)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")
	if err := enc.Encode(m); err != nil {
		return nil, err
	}
	return b.Bytes(), nil
}

// LoadAll loads every mission in fsys, which holds <track>/<nn>-<slug>/
// folders. Missions with problems are left out and reported in the error, so
// one broken mission does not hide the others.
func LoadAll(fsys fs.FS) ([]*Mission, error) {
	var missions []*Mission
	var errs []error
	for _, track := range Tracks {
		entries, err := fs.ReadDir(fsys, track)
		if errors.Is(err, fs.ErrNotExist) {
			continue
		}
		if err != nil {
			errs = append(errs, err)
			continue
		}
		seen := map[int]string{}
		for _, e := range entries {
			if !e.IsDir() {
				continue
			}
			dir := path.Join(track, e.Name())
			m, err := Load(fsys, dir)
			if err != nil {
				errs = append(errs, err)
				continue
			}
			if other, dup := seen[m.Number]; dup {
				errs = append(errs, fmt.Errorf("%s: mission number %d is already used by %s", dir, m.Number, other))
				continue
			}
			seen[m.Number] = dir
			missions = append(missions, m)
		}
	}
	slices.SortStableFunc(missions, func(a, b *Mission) int {
		if d := slices.Index(Tracks, a.Track) - slices.Index(Tracks, b.Track); d != 0 {
			return d
		}
		return a.Number - b.Number
	})
	return missions, errors.Join(errs...)
}

// Load reads and checks the mission in dir, for example docker/01-hello.
func Load(fsys fs.FS, dir string) (*Mission, error) {
	file := path.Join(dir, "mission.yaml")
	data, err := fs.ReadFile(fsys, file)
	if errors.Is(err, fs.ErrNotExist) {
		return nil, fmt.Errorf("%s: the file does not exist", file)
	}
	if err != nil {
		return nil, err
	}
	m, err := parse(data)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", file, err)
	}
	if m.Files, err = fs.Sub(fsys, dir); err != nil {
		return nil, err
	}
	if problems := m.check(dir); len(problems) > 0 {
		return nil, fmt.Errorf("%s: %s", file, strings.Join(problems, "; "))
	}
	return m, nil
}

func parse(data []byte) (*Mission, error) {
	dec := yaml.NewDecoder(bytes.NewReader(data))
	dec.KnownFields(true)
	var m Mission
	if err := dec.Decode(&m); err != nil {
		if errors.Is(err, io.EOF) {
			return nil, errors.New("the file is empty")
		}
		return nil, err
	}
	if m.User == "" {
		m.User = "root"
	}
	for _, s := range []*string{&m.Briefing, &m.Debrief.Issue, &m.Debrief.Note, &m.Debrief.Seen, &m.Debrief.Question, &m.Debrief.Answer} {
		*s = strings.TrimSpace(*s)
	}
	for i := range m.Debrief.Fix {
		m.Debrief.Fix[i].Command = strings.TrimSpace(m.Debrief.Fix[i].Command)
	}
	return &m, nil
}

var (
	dirName  = regexp.MustCompile(`^(\d\d)-[a-z0-9]+(-[a-z0-9]+)*$`)
	userName = regexp.MustCompile(`^[a-z_][a-z0-9_-]*$`)
	scripts  = []string{"setup.sh", "validate.sh", "solution.sh", "map.sh"}
)

// check returns every problem it finds, so an author can fix them in one go.
func (m *Mission) check(dir string) []string {
	var p []string
	add := func(format string, a ...any) { p = append(p, fmt.Sprintf(format, a...)) }
	text := func(field, s string) {
		if strings.TrimSpace(s) == "" {
			add("%s is empty", field)
		}
	}
	list := func(field string, l []string, low, high int) {
		switch n := len(l); {
		case low == high && n != low:
			add("%s needs exactly %d entries but has %d", field, low, n)
		case n < low:
			add("%s needs at least %d entry but has %d", field, low, n)
		case high > 0 && n > high:
			add("%s allows at most %d entries but has %d", field, high, n)
		}
		for i, s := range l {
			text(fmt.Sprintf("%s entry %d", field, i+1), s)
		}
	}

	track, base := path.Split(dir)
	track = path.Base(track)
	if m.Track != track {
		add("track is %q but the folder is in %q", m.Track, track)
	}
	if m.Number < 1 || m.Number > Size(m.Track) {
		add("number is %d but must be from 1 to %d", m.Number, Size(m.Track))
	}
	if want := ID(m.Track, m.Number); m.ID != want {
		add("id is %q but track and number make it %q", m.ID, want)
	}
	if g := dirName.FindStringSubmatch(base); g == nil {
		add("the folder name %q must look like 07-short-name", base)
	} else if g[1] != fmt.Sprintf("%02d", m.Number) {
		add("number is %d but the folder name starts with %s", m.Number, g[1])
	}
	if want := TierOf(m.Track, m.Number).XP; m.XP != want {
		add("xp is %d but missions in this tier give %d", m.XP, want)
	}
	if !userName.MatchString(m.User) {
		add("user %q is not a valid user name", m.User)
	}
	text("name", m.Name)
	text("briefing", m.Briefing)
	list("goals", m.Goals, 1, 4)
	list("practise", m.Practise, 1, 0)
	list("hints", m.Hints, 3, 3)
	list("guide", m.Guide, 1, 0)
	list("solution", m.Solution, 1, 0)
	text("debrief.issue", m.Debrief.Issue)
	if len(m.Debrief.Fix) == 0 {
		add("debrief.fix needs at least 1 command")
	}
	for i, f := range m.Debrief.Fix {
		field := fmt.Sprintf("debrief.fix command %d", i+1)
		text(field, f.Command)
		for j, part := range f.Parts {
			if len(part) != 2 || strings.TrimSpace(part[0]) == "" || strings.TrimSpace(part[1]) == "" {
				add("%s, part %d must be [part, what it does]", field, j+1)
			}
		}
	}
	text("debrief.seen", m.Debrief.Seen)
	text("debrief.question", m.Debrief.Question)
	text("debrief.answer", m.Debrief.Answer)
	for _, s := range scripts {
		if _, err := fs.Stat(m.Files, s); err != nil {
			add("%s is missing from the folder", s)
		}
	}
	return p
}

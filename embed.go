package main

import "embed"

// Only Docker is in the game. The other courses come later, and their folders
// stay out until then. The all: prefix keeps files whose names start with "." or "_".
//
//go:embed all:missions/docker
//go:embed all:images/docker
//go:embed all:runtime
var embedded embed.FS

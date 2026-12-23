//go:build !windows

package practice

import (
	"os"
	"syscall"
)

func processAlive(pid int) bool {
	err := syscall.Kill(pid, 0)
	return err == nil || err == syscall.EPERM
}

// stop interrupts docker, which then stops the plugins it started. If that
// takes too long, WaitDelay ends it.
func stop(p *os.Process) error { return p.Signal(os.Interrupt) }

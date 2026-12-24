#!/usr/bin/env bash
# Runs in the foreground, then the player presses Ctrl+C.
timeout -s INT 3 docker run hello-container

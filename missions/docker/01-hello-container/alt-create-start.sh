#!/usr/bin/env bash
# Two steps, and removed when it stops.
docker create --name web --rm hello-container && docker start web

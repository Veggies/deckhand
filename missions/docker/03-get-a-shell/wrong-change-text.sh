#!/usr/bin/env bash
# The file has other text in it, but it still exists.
docker exec status-page sh -c 'echo off > /app/maintenance.on'

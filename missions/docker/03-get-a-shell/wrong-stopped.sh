#!/usr/bin/env bash
# The file is gone, but the container was stopped.
docker exec status-page rm /app/maintenance.on
docker stop status-page

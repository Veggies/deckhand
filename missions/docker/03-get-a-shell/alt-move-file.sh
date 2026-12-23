#!/usr/bin/env bash
docker exec status-page mv /app/maintenance.on /tmp/
docker restart status-page

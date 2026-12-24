#!/usr/bin/env bash
# A chosen name, a published port and a restart policy.
docker run -d --name hello -p 8080:80 --restart unless-stopped hello-container:latest

#!/bin/bash
# Leaves a stopped container with old reports in its log.
podman run -d --name monitor disk-monitor:1.0 && sleep 1 && podman stop monitor

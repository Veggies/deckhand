#!/bin/bash
podman run -d --name m --restart always disk-monitor:1.0 && podman rename m monitor

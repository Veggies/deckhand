#!/bin/bash
podman create --name monitor localhost/disk-monitor:1.0 && podman start monitor

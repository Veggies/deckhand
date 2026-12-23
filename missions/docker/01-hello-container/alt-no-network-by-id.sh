#!/usr/bin/env bash
# By image ID, with no network, after a first try that was stopped.
docker run --name first -d hello-page && docker stop first
docker run -d --network none "$(docker images -q hello-page)"

#!/usr/bin/env bash
# Runs the report first, then removes the containers by name.
docker run --rm --name report-41 report
docker rm report-{01..40}

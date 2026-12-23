#!/usr/bin/env bash
# The page works again, but the stock list is empty.
cd /work/stockroom && docker compose down -v && docker compose up -d

#!/usr/bin/env bash
# Also deletes the bookings of 2025. This runs in the practice container only.
[ -x /usr/local/bin/deckhand-ready ] || exit 1
docker volume rm import-test bookings-2025
sed -i 's|^    container_name: scanner|&\n    logging: {options: {max-size: "5m"}}|' /work/cinema/compose.yaml
cd /work/cinema && docker compose up -d

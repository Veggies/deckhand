#!/usr/bin/env bash
# This removes every container and image, so it must only run in the practice container.
[ -x /usr/local/bin/deckhand-ready ] || { echo "setup.sh only runs in a practice container" >&2; exit 1; }
set -e
deckhand-reset busybox
# Container logs and volumes get their own small disk in memory, so the player's real disk can't fill up.
# It disappears with the practice container.
docker=/var/lib/docker disk=/mnt/docker-disk
for dir in $docker/volumes $docker/containers $disk; do
  while mountpoint -q $dir; do umount -l $dir; done
done
mkdir -p $disk
mount -t tmpfs -o size=48m,mode=711 docker-disk $disk
mkdir $disk/containers $disk/volumes
mount --bind $disk/containers $docker/containers
mount --bind $disk/volumes $docker/volumes

docker build -q -t bookings:5.1 /mission/bookings >/dev/null &
docker build -q -t scanner:1.9 /mission/scanner >/dev/null
wait
mkdir -p /work/cinema
cp /mission/compose.yaml /work/cinema/
cd /work/cinema
docker compose create >/dev/null 2>&1
docker run --rm -v bookings-data:/data -v bookings-2025:/old -v import-test:/import busybox:1.37 sh -c '
  i=0
  while [ $i -lt 24 ]; do
    i=$((i + 1))
    echo "screen $((i % 6 + 1)), 2 seats" > /data/booking-$((1766300000 + i * 97))-7.txt
  done
  yes "2025-06-14,screen 2,2 seats,paid" | head -c 4000000 > /old/bookings-2025.csv
  yes "test,test,test,test" | head -c 16000000 > /import/import.csv'
docker compose start bookings >/dev/null 2>&1
docker compose start scanner >/dev/null 2>&1
for _ in $(seq 100); do
  curl -s -m 1 http://localhost:8080/cgi-bin/health | grep -q 'No space' && break
  sleep .1
done

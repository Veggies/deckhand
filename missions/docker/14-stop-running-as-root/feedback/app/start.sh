#!/bin/sh
trap 'echo "feedback: stopped"; exit 0' INT TERM
errors=0
for file in /app/page.html /data/messages.txt; do
  if ! (: >> "$file") 2>/dev/null; then
    echo "feedback: can't write to $file: Permission denied"
    errors=1
  fi
done
if [ $errors = 1 ]; then
  echo "feedback: stopping"
  exit 1
fi
sh /app/make-page.sh
tcpsvd 0.0.0.0 8080 sh /app/answer.sh &
echo "feedback: listening on port 8080"
wait $!

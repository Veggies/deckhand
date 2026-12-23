#!/bin/sh
# Shows the entries. A POST request adds its text as a new entry.
if [ "$REQUEST_METHOD" = POST ]; then
  entry=$(head -c "${CONTENT_LENGTH:-0}" | tr -d '<>&\r\n')
  [ -n "$entry" ] && echo "$entry" >> /data/entries.txt
fi
printf 'Content-Type: text/html\r\n\r\n'
echo "<h1>Guestbook $VERSION</h1>"
if [ -s /data/entries.txt ]; then
  sed 's|.*|<p>&</p>|' /data/entries.txt
else
  echo "<p>There are no entries yet.</p>"
fi

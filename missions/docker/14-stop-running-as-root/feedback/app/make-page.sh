#!/bin/sh
# Writes the page with all messages to /app/page.html.
{
  echo '<h1>Feedback</h1>'
  echo '<ul>'
  sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s|.*|<li>&</li>|' /data/messages.txt
  echo '</ul>'
  echo '<form method="post" action="/"><input name="message"><button>Send</button></form>'
} > /app/page.html

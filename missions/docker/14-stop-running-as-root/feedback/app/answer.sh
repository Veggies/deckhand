#!/bin/sh
. /app/http.sh
request
case "$method $path" in
  'GET /')
    echo "feedback: GET / 200" >&2
    reply '200 OK' text/html "$(cat /app/page.html)" ;;
  'POST /')
    text=$(httpd -d "${body#message=}" | tr '\r\n' '  ')
    if { echo "$text" >> /data/messages.txt; } 2>/dev/null && sh /app/make-page.sh; then
      echo "feedback: POST / 200, message saved" >&2
      reply '200 OK' text/html '<p>Thank you for your message.</p>'
    else
      echo "feedback: POST / 500, can't save the message" >&2
      reply '500 Internal Server Error' text/html '<p>Your message was not saved.</p>'
    fi ;;
  *) reply '404 Not Found' text/html '<h1>Page not found</h1>' ;;
esac

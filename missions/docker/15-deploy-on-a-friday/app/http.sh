# Reads an HTTP request from stdin into $method, $path and $body.
request() {
  IFS=' ' read -r method path _
  length=0 body=
  while IFS= read -r line; do
    line=${line%"$(printf '\r')"}
    [ -n "$line" ] || break
    case $line in [Cc]ontent-[Ll]ength:*) length=${line#*: } ;; esac
  done
  [ "$length" -gt 0 ] 2>/dev/null && body=$(head -c "$length")
}

# reply STATUS TYPE BODY
reply() {
  printf 'HTTP/1.1 %s\r\nContent-Type: %s\r\nContent-Length: %s\r\nConnection: close\r\n\r\n%s\n' \
    "$1" "$2" $((${#3} + 1)) "$3"
}

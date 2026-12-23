#!/usr/bin/env bash
# Tests the mission terminal in throwaway containers.
#   bash runtime/test.sh                  Alpine and Debian
#   bash runtime/test.sh alpine fedora    the images you name
#   VERBOSE=1 bash runtime/test.sh        also lists the tests that pass
#   KEEP=1 bash runtime/test.sh alpine    keeps the container for a closer look
export MSYS_NO_PATHCONV=1
here=$(cd "$(dirname "$0")" && pwd)
command -v cygpath >/dev/null && here=$(cygpath -m "$here")
tmp=$(mktemp -d); wintmp=$tmp
command -v cygpath >/dev/null && wintmp=$(cygpath -m "$tmp")
made=() images=()
[ $# -gt 0 ] || set -- alpine debian

cleanup() {
  [ -n "${KEEP:-}" ] && { echo "Kept: ${made[*]}"; return; }
  local name
  for name in "${made[@]}"; do
    docker rm -f -v "$name" >/dev/null 2>&1
  done
  for name in "${images[@]}"; do docker rmi "$name" >/dev/null 2>&1; done
  rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

mkdir -p "$tmp/mission" "$tmp/image"
cat >"$tmp/image/Dockerfile" <<'END'
ARG BASE
FROM ${BASE}
LABEL deckhand=1
RUN if command -v apk; then apk add --no-cache bash tmux jq less ncurses-terminfo-base vim && ln -sf vim /usr/bin/vi; \
  elif command -v apt-get; then apt-get update && apt-get install -y --no-install-recommends tmux jq less ncurses-base ncurses-term vim-tiny; \
  else dnf install -y --setopt=install_weak_deps=False tmux jq less ncurses ncurses-base ncurses-term vim-minimal; fi
RUN adduser -D cook 2>/dev/null || useradd -m cook
CMD ["bash", "-c", "trap 'exit 0' TERM; while :; do sleep 1 & wait $!; done"]
END
cat >"$tmp/mission/mission.json" <<'END'
{"id":"docker-07","track":"docker","number":7,"name":"The test kitchen is closed","xp":100,"user":"root",
"briefing":"The `door` file says that the kitchen is closed, so nobody can come in to eat. The `lamp` file, however, says that the light is on.\n\nThe second paragraph is here to prove that several paragraphs work, and that `code in the middle` of a line wraps by its visible width.\n",
"goals":["The `door` file says open.","The `lamp` file still says on.","The kitchen has a `menu` file that everybody can read."],
"practise":[],"hints":["Run `cat door` first.","This is what the file looks like:\n\nfile `a`  do\n  text  here\nend\n\nThe hint ends here.\n","The third hint."],
"guide":["Read the files.","Change `door`.","Type this:\n\n    one  line\n      two\n\nThen save it.\n"],
"solution":["echo `echo open` > door","cat > x <<END\n\n  two  spaces\nEND\n","touch menu"]}
END
cat >"$tmp/mission/setup.sh" <<'END'
rm -rf /work; mkdir -p /work; cd /work
echo closed >door; echo on >lamp; chmod -R a+rwX /work
echo x >>/run/setup-count
END
cat >"$tmp/mission/validate.sh" <<'END'
id -un >/run/validated-by
[ "$(cat /work/door)" = open ] && echo pass || echo fail
[ "$(cat /work/lamp)" = on ] && echo pass || echo fail
[ -e /work/menu ] && echo pass || echo fail
END
cat >"$tmp/mission/map.sh" <<'END'
[ -e /tmp/map.json ] && { cat /tmp/map.json; exit; }
door=$(cat /work/door); ok=false; [ "$door" = open ] && ok=true
echo '{"nodes":[{"id":"you","state":"sending requests","ok":true},{"id":"web","state":"up","ok":true},{"id":"api","state":"'$door'","ok":'$ok'},{"id":"db","state":"up, no traffic","ok":null}],"edges":[{"from":"you","to":"web","ok":true},{"from":"web","to":"api","ok":true},{"from":"api","to":"db","ok":'$ok',"label":"no answer"}]}'
END

ok() { echo x >>"$log.passed"; [ -n "${VERBOSE:-}" ] && echo "  ok    $1"; return 0; }
bad() { echo x >>"$log.failed"; echo "  FAIL  $1"; screen | sed 's/^/        |/'; }
is() { if [ "$2" = "$3" ]; then ok "$1"; else echo "        got '$2', want '$3'"; bad "$1"; fi; }
x() { docker exec "$c" "$@"; }
# The outer tmux is a real terminal client: keys and sizes go through start.sh's attach.
outer() { x tmux -u -L outer "$@"; }
inner() { x tmux -u -S /run/deckhand/tmux.sock "$@"; }
screen() { outer capture-pane -p -t o; }
keys() { outer send-keys -t o "$@"; }
# see NAME PATTERN / gone NAME PATTERN: waits up to 6 seconds for the screen.
wait_for() {
  x bash -c 'for i in $(seq 60); do
    if tmux -u -L outer capture-pane -p -t o | grep -qE -- "$1"; then [ "$2" = 1 ] && exit 0; else [ "$2" = 0 ] && exit 0; fi
    sleep 0.1; done; exit 1' _ "$1" "$2"
}
see() { if wait_for "$2" 1; then ok "$1"; else bad "$1"; fi; }
gone() { if wait_for "$2" 0; then ok "$1"; else bad "$1"; fi; }
begin() { # COLS ROWS TERM
  outer kill-server >/dev/null 2>&1
  outer -f /dev/null set -s set-clipboard on \; new-session -d -s o -x "$1" -y "$2" \
    "TERM=$3 bash /opt/deckhand/start.sh; echo returned \$?; sleep 1000" \; set -g status off \; resize-window -t o -x "$1" -y "$2"
}
size() { outer resize-window -t o -x "$1" -y "$2"; }
shell_rows() { inner display -p -t deckhand:shell.bottom '#{pane_height}'; }
fresh() { # USER
  inner kill-server >/dev/null 2>&1
  x bash -c 'rm -rf /run/deckhand /tmp/map.json; sed -i "s/\"user\":\"[a-z]*\"/\"user\":\"$1\"/" /mission/mission.json; bash /mission/setup.sh' _ "$1"
}

part_keys() {
  fresh root; begin 80 24 xterm-256color
  see 'prompt' '^docker-07 \$'; see 'mission text' 'The test kitchen is closed'
  see 'goals' '^- The door file says open\.$'
  see 'bar at 80 columns' '^ Docker 7 of 20    0 of 3 goals met +Ctrl\+Y Menu$'
  is 'the goals take 4 rows at 80x24' "$(shell_rows)" 18
  gone 'the briefing is not above the shell' 'nobody can come in'
  keys 'echo typed-here' Enter; see 'typing goes to the shell' '^typed-here'

  # The letter works at once, in both cases
  keys C-y m; gone 'M hides the mission' 'kitchen is closed'
  x test -e /run/deckhand/hide-mission; is 'the choice is saved' $? 0
  keys C-y M; see 'upper case M shows it again' 'kitchen is closed'
  keys C-y h; see 'H opens Help' 'Press Esc to go back'; see 'Help shows the keys' '^Ctrl\+Y then P +Shows or hides the map'
  gone 'Help has no F-keys' 'F[0-9]'; see 'all of Help fits at 80x24' '^Commands'
  keys Escape; gone 'Esc closes Help' 'Press Esc'; see 'back in the shell' '^typed-here'
  keys C-y P; see 'P opens the map' 'Updates every second'; see 'map bar at 80 columns' 'goals met +Esc Hide map +Ctrl\+Y Menu$'
  keys Escape; gone 'Esc closes the map' 'Updates every'
  keys C-y p; see 'the map opens again' 'Updates every'; keys C-y p; gone 'P closes the map' 'Updates every'
  keys C-y h; see 'Help opens' 'Press Esc'; keys C-y p; see 'the map replaces Help' 'Updates every'; keys C-y h; see 'Help replaces the map' 'Press Esc'
  keys C-y h; gone 'H closes Help' 'Press Esc'

  keys C-y b; see 'B opens the briefing' 'nobody can come in'; see 'the briefing has the goals' '^Goals$'
  keys Escape; gone 'Esc closes the briefing' 'nobody can come in'; see 'back in the shell again' '^typed-here'
  keys C-y B; see 'the briefing opens again' 'nobody can come in'; keys C-y b; gone 'B closes the briefing' 'nobody can come in'

  # The menu. The time is measured inside the container.
  local menu='^ H Help  +M Hide mission  +B Briefing  +P Map  +Q Quit  +Esc Close'
  is 'the menu appears at once' "$(x bash -c '
    tmux -L outer send-keys -t o C-y
    for i in 1 2 3 4; do sleep 0.05; tmux -u -L outer capture-pane -p -t o | tail -1 | grep -q "Esc Close" && { echo yes; exit; }; done; echo late')" yes
  see 'the menu lists everything' "$menu"
  keys Escape; gone 'Esc closes the menu' 'Esc Close'
  keys C-y; see 'the menu opens again' "$menu"; keys z; gone 'an unknown letter closes the menu' 'Esc Close'
  keys C-y; see 'menu for M' "$menu"; keys M; gone 'M works in the menu' 'kitchen is closed'; keys C-y m; see 'mission is back' 'kitchen is closed'
  keys C-y p; see 'the map is open' 'Updates every'
  keys C-y; see 'the menu in the map' 'P Hide map'; keys p; gone 'P works in the map menu' 'Updates every'
  gone 'no menu left' 'Esc Close'; see 'mission shown' 'kitchen is closed'

  # tmux's own keys do nothing
  local before after key
  before=$(x bash -c 'tmux -u -S /run/deckhand/tmux.sock list-panes -s -F "#{pane_id} #{window_name}"')
  for key in c '"' % d : '&' x , '$' '[' z '!' 1 '?' w s Left Space C-o C-z; do keys C-y "$key"; done
  sleep 0.5; after=$(x bash -c 'tmux -u -S /run/deckhand/tmux.sock list-panes -s -F "#{pane_id} #{window_name}"')
  is 'no tmux windows or splits' "$after" "$before"
  see 'no detach and no tmux prompt' 'goals met +Ctrl\+Y Menu$'
  is 'only Deckhand keys are bound' "$(x bash -c 'tmux -u -S /run/deckhand/tmux.sock list-keys | grep -cE "bind-key +(-r +)?-T +(prefix|copy-mode-vi)|command-prompt|detach|new-window"')" 0

  # Programs get Ctrl+Y, F-keys and Esc
  keys C-u 'clear; cat -v' Enter; keys C-y C-y; keys F1 F3 F10 Enter
  see 'the program gets Ctrl+Y and the F-keys' '^\^Y\^\[OP\^\[OR\^\[\[21~$'; keys C-c
  docker exec -i "$c" bash -c 'cat >/tmp/esc.sh' <<'END'
stty raw -echo; printf 'ready\r\n'; dd bs=1 count=1 of=/dev/null 2>/dev/null; date +%s%3N >/tmp/esc.end; stty sane
END
  # BusyBox date has no milliseconds.
  if x date +%3N | grep -qE '^[0-9]{3}$'; then
    keys 'bash /tmp/esc.sh' Enter; see 'waiting for Esc' '^ready'
    local took
    took=$(x bash -c 's=$(date +%s%3N); tmux -L outer send-keys -t o Escape; sleep 0.5; echo $(( $(cat /tmp/esc.end) - s ))')
    if [ "$took" -lt 150 ]; then ok "Esc reaches a program in $took ms"; else bad "Esc took $took ms"; fi
  fi
  keys 'clear; vi /tmp/v' Enter; gone 'vi opens' 'docker-07 \$'; sleep 0.3
  keys i one Escape; sleep 0.05; keys o two Escape; sleep 0.05; keys 0 x :wq Enter; see 'vi closes' 'docker-07 \$'
  is 'Esc leaves insert mode in vi' "$(x cat /tmp/v | tr '\n' ' ')" 'one wo '

  keys C-y q; see 'Q asks' '\(y/n\)'; keys Escape; see 'Esc refuses' 'Ctrl\+Y Menu$'
  keys 'echo focus' Enter; see 'the shell still has the focus' '^focus'
  keys C-y Q; see 'Q asks again' '\(y/n\)'; keys y; see 'start.sh returns' '^returned 0'
  is 'result after Q' "$(x cat /run/deckhand/result)" quit

  # Another menu key, starting hidden
  fresh root; x bash -c 'mkdir -p /run/deckhand; : >/run/deckhand/hide-mission; echo "{\"menu\":\"C-g\"}" >/run/deckhand/keys.json'
  begin 140 40 xterm-ghostty
  see 'the bar shows the changed key' 'Docker 7 of 20    0 of 3 goals met +Ctrl\+G Menu$'
  keys C-g h; see 'Help shows the changed key' '^Ctrl\+G then H +Help'; keys Escape; gone 'Help closes' 'Press Esc'
  keys C-g; see 'the menu shows Show mission' 'M Show mission'; keys Escape; gone 'the menu closes' 'Esc Close'
  keys 'clear; cat -v' Enter; gone 'cat waits' 'docker-07 \$'; keys C-y Enter; see 'Ctrl+Y is free' '^\^Y$'; keys C-c
  inner kill-server; x bash -c 'echo "{\"menu\":\"C-m\"}" >/run/deckhand/keys.json'; begin 80 24 xterm-256color
  see 'an unusable key becomes Ctrl+Y' 'Ctrl\+Y Menu$'
}

part_screen() {
  fresh root; begin 80 24 xterm-256color; see 'prompt' '^docker-07 \$'
  # Map
  keys C-y p; see 'map draws four boxes at 80 columns' '┌.*┐'; see 'map label' 'no answer'
  see 'the map reaches the last column' '─┐$'
  see 'legend' 'Solid: working. Outline: not working or not used.'
  x bash -c 'echo open >/work/door'; see 'map refreshes' ' open '; x bash -c 'echo closed >/work/door'
  x bash -c 'echo "{\"nodes\":[{\"id\":\"lb\",\"state\":\"up\",\"ok\":true},{\"id\":\"one\",\"state\":\"up\",\"ok\":true},{\"id\":\"two\",\"state\":\"down\",\"ok\":false}],\"edges\":[{\"from\":\"lb\",\"to\":\"one\",\"ok\":true},{\"from\":\"lb\",\"to\":\"two\",\"ok\":false}]}" >/tmp/map.json'
  see 'branching edges' '[├┤┌└]─|└╌'
  size 44 24; see 'the legend wraps' '^used\.$|^or not used\.$|^not used\.$'
  x rm /tmp/map.json; see 'narrow map becomes a list' '■ web +up'
  size 140 40; see 'wide map draws boxes again' '└─'; keys Escape; gone 'the map closes' 'Updates every'

  # The bar never cuts a word
  see 'wide bar' '^ Docker 7 of 20    0 of 3 goals met +Ctrl\+Y Menu$'
  local w line word
  for w in 100 79 72 60 50 40 30 20 14; do
    size $w 24; sleep 0.6; line=$(screen | tail -n 1)
    word=$(tr -s ' ' '\n' <<<"$line" | grep -vxE '|Docker|7|of|20|0|3|0/3|goals|met|Ctrl\+Y|Menu')
    if [ -z "$word" ] && [[ $line == *'Ctrl+Y Menu' ]]; then ok "bar at $w columns"; else bad "bar at $w columns: $line"; fi
  done
  size 80 24; see 'bar at 80 again' 'Docker 7 of 20    0 of 3 goals met +Ctrl'
  x bash -c 'cp /mission/mission.json /tmp/m; jq ".track=\"ansible\" | .number=17" /tmp/m >/mission/mission.json; : >/run/deckhand/hide-mission; bash /opt/deckhand/ui.sh goals; bash /opt/deckhand/ui.sh act map x'
  see 'the longest bar at 80 columns' '^ Ansible 17 of 20    0 of 3 goals met +Esc Hide map +Ctrl\+Y Menu$'
  x bash -c 'jq ".track=\"podman\"" /tmp/m >/mission/mission.json; bash /opt/deckhand/ui.sh goals'
  see 'Podman has 10 missions' '^ Podman 7 of 10 '
  x bash -c 'cat /tmp/m >/mission/mission.json; bash /opt/deckhand/ui.sh act map x; bash /opt/deckhand/ui.sh act mission x'
  see 'the mission is back' 'kitchen is closed'

  # A briefing that is too long for the window
  x bash -c 'jq ".briefing += (\"\n\nMore text follows here to fill the rows. \" * 14) + \"The very end.\"" /tmp/m >/mission/mission.json'
  keys C-y b; see 'a long briefing scrolls' 'Scroll with the arrow keys'; gone 'the end is not visible yet' 'The very end'
  keys NPage NPage NPage; see 'Page Down reaches the end' 'everybody can read\.$'
  keys PPage PPage PPage; see 'Page Up goes back' '^The test kitchen is closed$'
  keys Down Down Down; gone 'the down arrow scrolls' '^The test kitchen is closed$'; keys Up Up Up; see 'the up arrow scrolls' '^The test kitchen is closed$'
  keys S-Down S-Down; gone 'Shift+Down scrolls the briefing' '^The test kitchen is closed$'
  keys S-Up S-Up S-Up; see 'Shift+Up scrolls the briefing' '^The test kitchen is closed$'
  keys Escape; gone 'Esc closes the long briefing' 'Press Esc'
  is 'a long briefing takes no rows from the shell' "$(shell_rows)" 18
  x bash -c 'cat /tmp/m >/mission/mission.json'

  # Resize
  size 40 24; see 'the goals wrap at 40' '^- The kitchen has a menu file that$'; is 'the goals get the rows they need' "$(shell_rows)" 17
  size 140 40; see 'the goals fit again at 140' 'everybody can read\.$'
  keys C-y b; see 'the briefing uses the width' 'nobody can come in to eat\. The lamp file'
  size 80 24; gone 'the briefing rewraps' 'nobody can come in to eat\. The lamp file'; keys Escape; gone 'the briefing closes' 'Press Esc'
  is 'shell size after the resize' "$(shell_rows)" 18
  # A line exactly as wide as the terminal must keep its last character.
  local full='- The kitchen has a menu file that everybody can read.'
  size ${#full} 40; see 'a full-width line keeps its last character' '^- The kitchen .* read\.$'; size 80 24

  # Reattach, scrollback and an unknown TERM
  keys 'seq 200' Enter; see 'long output' '^200$'
  outer kill-server; begin 100 30 xterm-ghostty-missing; see 'reattach keeps the shell' '^200$'
  is 'the mouse stays with the terminal' "$(outer display -p -t o '#{mouse_any_flag}')" 0
  keys S-PPage; see 'Shift+Page Up scrolls the shell' '^15[0-9]$'
  keys C-y p; see 'the map opens while scrolled' 'Updates every'; keys Escape; gone 'map closes' 'Updates every'
  keys Escape; see 'Escape leaves the scrollback' '^200$'
  keys 'seq 200' Enter; see 'long output again' '^200$'
  see 'the mission text is complete after the resize' '^The test kitchen'; gone 'nothing old stays on the screen' 'Scroll with Shift'
  keys S-PPage; see 'scrollback' '^17[0-9]$'
  keys C-y; see 'the menu opens while scrolled' 'Esc Close'; keys Escape; gone 'and closes' 'Esc Close'
  keys S-PPage; see 'scrollback again' '^17[0-9]$'
  keys e c h o Space b a c k; see 'typing leaves the scrollback' '\$ echo back$'; keys Enter
}

part_commands() {
  fresh root; begin 80 24 xterm-256color; see 'prompt' '^docker-07 \$'
  keys clear Enter hints Enter; see 'first hint' '^Hint 1: Run cat door first'; see 'the next hint is locked' '^Hint 2: locked'
  keys clear Enter hints Enter; see 'second hint' '^Hint 2: This is what'; see 'the first hint is unlocked' '^Hint 1: unlocked'; see 'the third hint is locked' '^Hint 3: locked'
  see 'a hint keeps code exactly' '^file .a.  do$'; see 'a hint keeps indentation' '^  text  here$'; see 'a hint wraps its prose' '^The hint ends here'
  keys clear Enter hints Enter; see 'third hint' '^Hint 3: The third hint'; see 'nothing is locked' 'Type hints again to see all'; gone 'no locked hint' 'locked$.*Hint 3: locked'
  keys clear Enter hints Enter; see 'all hints: first' '^Hint 1: Run cat door first'; see 'all hints: last' 'every hint\. Type guide'
  keys clear Enter guide Enter; see 'guide' '^2\. Change door\.'; see 'code in the guide keeps its indent' '^       one  line$'; see 'second code line' '^         two$'; see 'text after code' '^   Then save it\.$'
  keys solution Enter; see 'solution keeps backticks' '^echo `echo open` > door$'; see 'solution keeps indentation' '^  two  spaces$'
  is 'solution is exact' "$(x bash /opt/deckhand/bin/solution | tr '\n' '~')" 'echo `echo open` > door~cat > x <<END~~  two  spaces~END~touch menu~'
  keys clear Enter validate Enter; see 'validate fails' '^fail  The door file'; see 'validate passes a goal' '^pass  The lamp file'; gone 'no hint reminder when all are unlocked' 'unlock the next hint'
  see 'bar shows the goals' '1 of 3 goals met'
  keys 'touch junk' Enter; keys restart Enter; see 'restart asks' 'everything you changed\. \(y/n\)'
  keys n; keys 'ls' Enter; see 'restart can be refused' '^door +junk'
  keys clear Enter; keys restart Enter; see 'restart asks again' '\(y/n\)'; keys y
  see 'restart runs setup.sh' 'The mission is back at the start'; see 'restart clears the goals' '0 of 3 goals met'
  keys clear Enter ls Enter; see 'the shell is in the new /work' '^door +lamp'
  keys exit Enter; see 'exit does not lose the mission' 'Deckhand started a new one'
  keys 'echo open >door; touch menu; validate' Enter
  see 'full success' 'You met every goal'; see 'asks for a key' 'Press any key to finish'; see 'bar is full' '3 of 3 goals met'
  keys x; see 'the session ends' '^returned 0'; is 'result after passing' "$(x cat /run/deckhand/result)" passed
}

# A mission user who is not root
part_user() {
  fresh cook; begin 80 24 xterm-256color; see 'prompt for cook' '^docker-07 \$'
  keys 'clear; id -un; cd /work' Enter; see 'the shell runs as cook' '^cook'
  keys C-y m; gone 'the menu key works as cook' 'kitchen is closed'; keys C-y m; see 'and back' 'kitchen is closed'
  keys 'clear; hints' Enter; see 'hints as cook' '^Hint 1: Run'
  keys 'clear; validate' Enter; see 'validate as cook' '^fail  The door'; see 'a failed validate offers a hint' '^Type hints to unlock the next hint'; see 'bar as cook' '1 of 3 goals met'
  is 'validate.sh ran as root' "$(x cat /run/validated-by)" root
  keys 'clear; tmux -S /run/deckhand/tmux.sock ls; echo x >/run/deckhand/result' Enter; see 'cook cannot reach tmux' 'ermission denied'
  x test -e /run/deckhand/result; is 'cook cannot write the result' $? 1
  keys 'clear; sleep 50 & jobs' Enter; see 'job control works' 'Running'; gone 'no job control warning' 'no job control'
  keys 'clear; restart' Enter; see 'restart as cook' '\(y/n\)'; keys y; see 'restart worked' 'back at the start'
  keys 'clear; skip' Enter; see 'skip asks' 'get XP for it'; keys y; see 'skip ends the session' '^returned 0'
  is 'result after skip' "$(x cat /run/deckhand/result)" skip
  fresh cook; begin 80 24 xterm-256color; see 'cook again' '^docker-07 \$'
  keys 'echo open >door; touch menu; validate' Enter; see 'cook passes' 'Press any key to finish'; keys x
  see 'session ends for cook' '^returned 0'; is 'result for cook' "$(x cat /run/deckhand/result)" passed
  is 'nothing keeps running' "$(x bash -c 'cat /proc/[0-9]*/cmdline 2>/dev/null | tr "\0" " " | grep -c "[s]eacook/broker.sh"')" 0
}

# Every part has its own container, and all parts run at the same time.
parts=${PARTS:-keys screen commands user}
for distro in "$@"; do
  for part in $parts; do made+=("deckhand-test-rt-${distro//[^a-z0-9]/-}-$part"); done
  images+=("deckhand-test-rt-${distro//[^a-z0-9]/-}")
done
# One build at a time. The Docker client on Windows can hang on two at once.
for distro in "$@"; do
  case $distro in alpine) base=alpine:3.22 ;; debian) base=debian:12-slim ;; fedora) base=fedora:42 ;; *) base=$distro ;; esac
  image=deckhand-test-rt-${distro//[^a-z0-9]/-}
  if ! timeout 300 docker build -q --label deckhand=1 --build-arg "BASE=$base" -t "$image" "$wintmp/image" >/dev/null; then
    echo x >"$tmp/$image.failed"; echo "  FAIL  The image for $distro did not build." >"$tmp/$image.txt"; continue
  fi
  for part in $parts; do
    (
      c=$image-$part log=$tmp/$c
      docker rm -f -v "$c" >/dev/null 2>&1
      docker run -d --label deckhand=1 --name "$c" "$image" >/dev/null
      x mkdir -p /opt
      docker cp -q "$here" "$c:/opt/deckhand"; docker cp -q "$wintmp/mission" "$c:/mission"
      "part_$part" >"$log.txt" 2>&1
    ) &
  done
done
wait
for file in "$tmp"/*.txt; do
  name=${file##*/deckhand-test-rt-}; echo "${name%.txt}"; cat "$file"
done
count() { cat "$tmp"/*."$1" 2>/dev/null | wc -l | tr -d ' '; }
failed=$(count failed)
echo "$(count passed) passed, $failed failed"
[ "$failed" = 0 ]

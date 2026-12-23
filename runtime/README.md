# Mission terminal

These files are copied to `/opt/deckhand` in every practice container. The app runs `bash /opt/deckhand/start.sh` through `docker exec -it`. The script returns when the mission terminal closes.

The image needs `bash`, `tmux` 3.3 or later, `jq`, `less`, terminfo, and either GNU coreutils or BusyBox.

| File | What it does |
|---|---|
| `start.sh` | Starts or reattaches the tmux session. Replaces a `TERM` that has no terminfo entry with `xterm-256color`. |
| `tmux.conf` | Colours and scrollback |
| `ui.sh` | The bar and its menu, key bindings, pane sizes, and switching to the map and Help |
| `shell.sh`, `bashrc` | The player's bash. If it closes, a new one starts. |
| `mission.sh`, `briefing.sh`, `map.sh`, `help.sh` | The name and goals above the shell, and the briefing, map and Help screens |
| `bin/`, `client.sh` | The commands the player types |
| `core.sh`, `broker.sh` | The part of each command that runs as root |
| `lib.sh` | Functions that the other scripts share |
| `test.sh` | Tests for all of the above. Needs Docker. |

## Commands when the player is not root

tmux, `setup.sh`, `map.sh` and `validate.sh` always run as root. When the mission's `user` is not root:

1. The command, such as `validate`, runs `client.sh` as the player. It asks the questions and reads the key presses.
2. `client.sh` writes one line to the pipe `/run/deckhand/bus/request`: an id, the command name, whether to use colour, and the width.
3. `broker.sh`, which runs as root, checks the line against a fixed list of commands and runs `core.sh`. No text from the player reaches a shell.
4. `core.sh` writes its output to a file that `client.sh` prints as it grows.

The player can't write to the rest of `/run/deckhand` and can't connect to the tmux socket. When the player is root, `client.sh` runs `core.sh` directly.

## Text

- Text between backticks is shown in cyan without the backticks. Text with an odd number of backticks is left as it is.
- Line breaks in hints and guide steps are kept. A paragraph that has an indented line in it is printed exactly, without wrapping or colour.
- `solution` prints every command exactly.
- Only the name and the goals are shown above the shell. The shell keeps at least half of the window and at least 10 rows, and goals that don't fit scroll.
- The whole briefing has its own window, which scrolls when it is too long.

## Map

`ok` has three values. `true` is solid green, and `false` is a red outline. `null`, or no `ok` at all, is an outline in the normal text colour and means "not used". The map becomes a list when the drawing doesn't fit.

## Keys

The menu key is Ctrl+Y. `/run/deckhand/keys.json` can change it, in tmux notation: `{"menu": "C-g"}`. Deckhand uses Ctrl+Y when the key in the file isn't usable.

- The menu key switches tmux to the key table `deckhand`, which waits for one key. H, M, B, P and Q act at once. The menu key again sends that key to the program. Escape and all other keys end the wait.
- The bar shows the menu at once, until the next key.
- `ui.sh` writes the text of the bar and the menu. On narrow terminals the bar shortens the goals first, then leaves out the goals and the mission number. "Ctrl+Y Menu" always stays.
- None of tmux's own key bindings exist. F-keys and Escape go to the program in the shell, and Escape takes about 20 ms.
- Shift+Up and Shift+Down scroll the briefing, or goals that don't fit. Shift+Page Up scrolls the shell. Typing goes back to the prompt.
- tmux doesn't use the mouse. Selecting, copying and pasting work as they normally do in the player's terminal.

## Tests

```sh
bash runtime/test.sh                 # Alpine and Debian
bash runtime/test.sh fedora          # one image
PARTS=keys bash runtime/test.sh      # one part: keys, screen, commands or user
VERBOSE=1 bash runtime/test.sh       # also lists the tests that pass
```

Every part runs in its own container, and all of them run at the same time.

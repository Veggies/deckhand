# Deckhand

Learn Docker by fixing broken systems in your terminal.

- 20 missions, from beginner to advanced
- Real containers and real commands
- Free and open source

## Install

There's no installer yet, so you build it yourself. You need [Docker](https://docs.docker.com/get-started/get-docker/), [Git](https://git-scm.com/downloads) and [Go](https://go.dev/dl/) 1.27.5 or newer.

```sh
git clone https://github.com/Veggies/deckhand.git
cd deckhand
go build
```

Start Docker, then run `./deckhand` (Mac or Linux) or `.\deckhand.exe` (Windows). You need to be online the first time, because Deckhand builds its practice image then.

It's only been tested on Windows so far. The Docker course is the only one you can play, and the name might still change.

Missions run in privileged containers, because each one runs its own copy of Docker inside. Don't run Deckhand on a machine where that's a problem.

## How to play

1. Pick a mission.
2. Read what is broken.
3. Fix it in the terminal.
4. Type `validate`.

| Command | What it does |
|---|---|
| `hints` | Shows the next hint |
| `guide` | Shows the steps |
| `solution` | Shows the answer |
| `validate` | Tests your fix |
| `restart` | Resets the mission |
| `skip` | Moves to the next mission without XP |
| `quit` | Leaves the mission |

| Key | What it does |
|---|---|
| `Ctrl+Y` then `H` | Help |
| `Ctrl+Y` then `M` | Hide or show the goals |
| `Ctrl+Y` then `B` | Show the whole briefing |
| `Ctrl+Y` then `P` | Show or hide the map |
| `Ctrl+Y` then `Q` | Quit |

Progress saves automatically.

## Update

Run `git pull`, then `go build` again.

## Uninstall

Remove the practice containers and the image, then delete the folder you cloned:

```sh
docker rm -f -v $(docker ps -aq --filter label=deckhand=1)
docker rmi deckhand/docker:dev
```

## Problems

| Problem | Fix |
|---|---|
| `Docker isn't running` | Start Docker, then run Deckhand again. |
| A mission is stuck | Type `restart`. |

## License

[MIT](LICENSE)

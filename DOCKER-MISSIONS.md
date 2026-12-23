# Docker missions

The text of all 20 missions in the order you see it in the game. The hints, guide and fix give away the answers.

## 1. Hello, container

The hello page won't load. You have an image for it, but its container was never started.

**Goals**

- A container is running from the image
- The hello page loads

**Hints**

1. You already have the image. Check whether any container is running from it.
2. Run `docker images` to list your images, then `docker ps` to list the running containers. You'll find `hello-page` in the first list only.
3. Start a container from the `hello-page` image with `docker run`. Put `-d` before the image name, so the container runs in the background and you get your prompt back.

**Guide**

1. Run `docker images`. An image is a read-only package with a program and the files it needs to run. You already have `hello-page`, so there's nothing to download.
2. Run `docker ps`. This lists running containers. A container is what you start from an image to run its program, and you don't have any running yet, so you only see column headings.
3. Run `docker run -d hello-page`. This creates a container from the image and starts it in the background. The long string of letters and numbers it prints is the new container's ID. If you don't get your prompt back, you left out `-d`. Press `Ctrl+C` to stop the container and run the command again with it.
4. Run `docker ps` again. Your container is in the list with a status that starts with `Up`. Docker gave it a random name because you didn't pick one.
5. Run `validate` to test your fix.

### After you finish mission 1

**The issue**

You had the `hello-page` image, but nothing was running from it. An image is only the package, and its program doesn't run until you start a container.

**The fix**

```
docker run -d hello-page
```

| Part | What it does |
|---|---|
| `docker run` | Creates a new container from an image and starts it |
| `-d` | Runs it in the background, so you get your prompt back (short for `--detach`) |
| `hello-page` | The image to start from |

**Note**

Every `docker run` makes another container, even when the image is the same, and each one gets a random name. You can pick your own with `--name`, which you'll do in the next mission.

You can't open this page in your own browser, because the container is on its own private network. Mission 4 covers how to connect a port.

**Where it happens**

You run `docker pull nginx`, see it in `docker images` and wonder why the page won't load. Pulling only downloads the image.

**Question:** What's the difference between an image and a container?

**Answer:** An image is a read-only package with a program and the files it needs. A container is what you create from an image to run that program. You can create as many containers as you want from the same image.

**You practiced**

- Checking which images you have and which containers are running.
- Starting a container from an image.
- Keeping it running in the background.

---

## 2. Check the logs

The orders app is down. Its container stopped right after it started.

**Goals**

- A container named `orders` is running
- The app is taking live orders

**Hints**

1. Docker keeps a stopped container and everything its program printed. Find the container and read its log.
2. Run `docker ps -a` to list every container, including the stopped ones. Then run `docker logs` with the container's name after it. The error tells you which setting is missing.
3. The program needs `ORDERS_MODE` set to `live`. That's an environment variable, a setting a program reads when it starts. Start a new container from the `orders` image with `docker run -d`, and before the image name, use `--name` to call it `orders` and `-e` to set the variable.

**Guide**

1. Run `docker ps`. The list is empty, because it only shows running containers.
2. Run `docker ps -a` to include the stopped ones. There's a container called `brave_turing`, made from the `orders` image, with the status `Exited (1)`. The 1 is the program's exit code, and anything other than 0 means it ended with an error.
3. Run `docker logs brave_turing`. A container's log is whatever its program printed. The last line says `ORDERS_MODE` isn't set, and that `live` is the value for real orders.
4. Run `docker run -d --name orders -e ORDERS_MODE=live orders`. `-e` sets an environment variable, which is a setting a program reads when it starts. The first `orders` is the container's name and the last one is the image. If Docker says the name `/orders` is already in use, remove the container from your last try with `docker rm -f orders` and run this again.
5. Run `docker ps`. The `orders` container is up.
6. Run `docker logs orders`. The last line says the service is taking live orders.
7. Run `validate` to test your fix.

### After you finish mission 2

**The issue**

The `orders` program won't run without the environment variable `ORDERS_MODE`. The container was started without it, so the program printed an error and quit. When a container's program quits, the container stops.

**The fix**

```
docker run -d --name orders -e ORDERS_MODE=live orders
```

| Part | What it does |
|---|---|
| `--name orders` | Names the container `orders`, so it doesn't get a random name |
| `-e ORDERS_MODE=live` | Sets the environment variable `ORDERS_MODE` to `live` in the container (short for `--env`) |

**Note**

Restarting the old container gives you the same error. You can't add an environment variable to a container that already exists, so you need a new one.

Docker's options have to go before the image name. Anything after it is treated as the command to run in the container.

**Where it happens**

The official `postgres` image does exactly this. Start it without `POSTGRES_PASSWORD` and it stops right away. `docker ps` shows nothing, and the reason is in `docker logs`.

**Question:** A container stops right after you start it. How do you find out why?

**Answer:** Read its log. Run `docker ps -a` to get the container's name and exit code, then run `docker logs` with that name to see what the program printed before it quit.

**You practiced**

- Finding containers that have stopped.
- Reading a container's log.
- Starting a container with a name and an environment variable.

---

## 3. Get a shell

A container is running, but its status page is stuck on `Down for maintenance`.

**Goals**

- The container is still running
- The status page loads instead of the maintenance message

**Hints**

1. The container is running, and its own program is sending the maintenance page. Look at the files next to that program, inside the container.
2. Run `docker exec -it status-page sh` to open a shell in the container (a shell runs the commands you type). List the files in `/app` with `ls`, and read the one about maintenance with `cat`.
3. The program sends the maintenance page for as long as `/app/maintenance.on` exists. Delete the file with `rm` in the container's shell, then leave with `exit`.

**Guide**

1. Run `docker ps`. This time the container is up, so the program hasn't crashed.
2. Run `docker logs status-page`. It answered the last requests with `503 maintenance page`, so it's sending that page on purpose.
3. Run `docker exec -it status-page sh` to open a shell in the container. A container has its own files, and the shell lets you look around in them. Your prompt changes to `/app #`, which means you're in the container's `/app` folder.
4. Run `ls`. You'll see `maintenance.on`, `server.sh` and `www`.
5. Run `cat maintenance.on` to read that file. It's about a database upgrade on Sunday, December 20, and nobody deleted it afterward.
6. Run `rm maintenance.on` to delete it.
7. Run `exit` to get back to your normal prompt. The container keeps running, and `validate` only works out here.
8. Run `docker exec status-page wget -qO- http://127.0.0.1`. `docker exec` can also run a single command without opening a shell. This one requests the page and prints it, and you'll see the state of each service.
9. Run `validate` to test your fix.

### After you finish mission 3

**The issue**

The program in `status-page` checks for the file `/app/maintenance.on` and sends the maintenance page if it's there. The file was created for a database upgrade and never got deleted.

**The fix**

```
docker exec -it status-page sh
rm maintenance.on
exit
```

| Part | What it does |
|---|---|
| `docker exec` | Runs a command in a container that's already running |
| `-it` | Connects your keyboard and screen to the command, so you can type in the shell (short for `--interactive --tty`) |
| `sh` | The command to run, which is the container's shell |

**Note**

Restarting the container doesn't help, because it keeps its changed files. A new container from the same image wouldn't have the file at all. Changes you make in a container never end up in the image.

**Where it happens**

WordPress works like this. It creates a file named `.maintenance` during an update, and if the update fails halfway, every visitor sees "Briefly unavailable for scheduled maintenance" until you delete that file.

**Question:** What's the difference between `docker run` and `docker exec`?

**Answer:** `docker run` creates a new container from an image and starts it. `docker exec` runs an extra command in a container that's already running.

**You practiced**

- Opening a shell in a running container.
- Reading and changing a container's files.

---

## 4. Port 80 is taken

The shop is stuck on version 1.0. Version 2.0 won't start because port 80 is already in use.

**Goals**

- Version 2.0 is running in a container named `shop`
- Port 80 shows version 2.0

**Hints**

1. Version 1.0 is still answering on port 80, so its container is still running somewhere. Find it.
2. Run `docker ps -a` and compare the `PORTS` and `STATUS` columns. Which container has port 80, and did `shop` ever start?
3. Stop `shop-old` with `docker stop` to free port 80. The `shop` container that never started is still using the name, so remove it with `docker rm`. Then start `shop` again from `shop:2.0`, with `-p` to connect port 80 to port 8080 in the container.

**Guide**

1. Run `docker ps -a`. `shop` has the status `Created`, which means it never started. `shop-old` is still running version 1.0, and its `PORTS` column says `0.0.0.0:80->8080/tcp`. A port is a number that says which program a request is for, and only one program can use a port at a time.
2. Run `docker stop shop-old` to stop the old version and free port 80.
3. Run `docker rm shop` to remove the container that never started. Two containers can't have the same name, so the new one can't be called `shop` while this one exists.
4. Run `docker run -d --name shop -p 80:8080 shop:2.0` to start the new version. `-p` publishes a port, which means it connects a port outside the container to one inside. The outside port comes first.
5. Run `docker ps`. `shop` has port 80 now.
6. Run `curl http://localhost`. `curl` requests a page and prints it, and this one says version 2.0.
7. Run `validate` to test your fix.

### After you finish mission 4

**The issue**

`shop-old` was still running version 1.0 on port 80, and two containers can't publish the same port. Docker created the new `shop` container but couldn't start it.

**The fix**

```
docker stop shop-old
docker rm shop
docker run -d --name shop -p 80:8080 shop:2.0
```

| Part | What it does |
|---|---|
| `docker stop` | Ends the program in a container, which frees its ports |
| `docker rm` | Removes a stopped container, which frees its name |
| `-p 80:8080` | Connects port 80 to port 8080 in the container (short for `--publish`) |
| `shop:2.0` | The image `shop` with the tag `2.0`. A tag usually says which version it is |

**Note**

Once port 80 is free, `docker start shop` works too. The failed `docker run` left behind a container with the right name and port, and this starts it.

`shop-old` still exists. Remove it with `docker rm shop-old` when you're sure you won't go back to it.

**Where it happens**

The other program doesn't have to be a container. On a Mac, AirPlay Receiver uses port 5000, which is also the default for Flask. You get the same kind of error, and nothing in `docker ps` explains it.

**Question:** What does `-p 80:8080` mean?

**Answer:** It publishes a port. Requests to port 80 go to port 8080 in the container.

**You practiced**

- Finding out which container has a port.
- Stopping and removing containers.
- Publishing a container's port.

---

## 5. 40 dead containers

You've got 40 old report containers piled up. Remove them, then run the report once more without leaving another one behind.

**Goals**

- All 40 old report containers are gone
- The `shop` container is still running
- The `invoices` container is still there
- The report ran again and didn't leave a container behind

**Hints**

1. There are 42 containers in the full list. `shop` is running and `invoices` is stopped, and both have to stay. Pick out the reports by name, because removing everything that's stopped would take `invoices` too.
2. Run `docker ps -a --filter name=report-` to list only the reports. Then look through `docker rm --help` and `docker run --help`. One command can remove many containers, and there's an option that removes a container as soon as it exits.
3. You don't have to type 40 names. Add `-q` to the filtered `docker ps -a` command so it prints only container IDs, then put that whole command between `$(` and `)` after `docker rm`. When they're gone, run the `report` image with `--rm` before the image name.

**Guide**

1. Run `docker ps -a`. Among all the reports there are two containers you have to keep, `shop` and `invoices`.
2. Run `docker ps -a --filter name=report-`. Now you only get containers with `report-` in their name.
3. Run `docker ps -aq --filter name=report-`. With `-q` you get only the container IDs, which is what `docker rm` needs.
4. Run `docker rm $(docker ps -aq --filter name=report-)`. The shell runs the part between `$(` and `)` first, then puts the IDs it prints after `docker rm`.
5. Run `docker ps -a` again. Only `shop` and `invoices` are left. If `invoices` is missing, its files are gone too, because Docker deletes them along with the container. Run `restart` to reset the mission.
6. Run `docker run --rm report`. The report takes a few seconds and ends with `The report is finished.`
7. Run `docker ps -a` one last time. `--rm` removed the report's container. If you forgot it, there's a new one in the list with a random name. Remove that one with `docker rm` and run the report again with `--rm`.
8. Run `validate` to test your fix.

### After you finish mission 5

**The issue**

Docker keeps a container after its program ends. The report was run every night without `--rm`, so every night left one more container behind.

**The fix**

```
docker rm $(docker ps -aq --filter name=report-)
docker run --rm report
```

| Part | What it does |
|---|---|
| `$(...)` | Runs the command between the parentheses first and puts its output here |
| `-aq` | Lists all containers (`-a`) and prints only their IDs (`-q`) |
| `--filter name=report-` | Only lists containers with `report-` in their name |
| `--rm` | Removes the container when its program ends |

**Note**

You'll see `docker container prune` recommended for this. It removes every stopped container, so here it would've taken `invoices` and its files too.

**Where it happens**

Anything on a schedule does this, such as a nightly backup in cron or tests on a build machine. Nobody notices until `docker ps -a` prints hundreds of lines.

**Question:** When would you use `docker run --rm`?

**Answer:** When a container does one job and you don't need it afterward, such as a report, a test run or a backup. Docker removes it as soon as the job ends.

**You practiced**

- Filtering a long list of containers.
- Removing a lot of containers with one command.
- Running a container that cleans up after itself.

---

## 6. Write a Dockerfile

The menu page has no image yet. Build one from the files in `/work/menu` and start it. Use `busybox:1.37` as the base image.

**Goals**

- You have an image named `menu`
- A container from that image starts the page without an extra command
- The page loads on port 8080

**Hints**

1. Docker builds an image from a Dockerfile, a text file with the steps to follow. There isn't one yet, so you're writing it. Start by finding out which file in `/work/menu` starts the page.
2. Run `ls /work/menu`, then `cat /work/menu/start.sh`. The image needs both files, and the container has to run `start.sh` when it starts. In a Dockerfile, `COPY` adds files and `CMD` sets the command to run.
3. Create `/work/menu/Dockerfile` with three steps. `FROM` names the base image, `COPY` puts the files in a folder in the image, and `CMD` runs `start.sh` from that folder with `sh`. Build it with `docker build` and name it `menu`. Then start a container that publishes its port 80 on port 8080.

**Guide**

1. Run `cd /work/menu`, then `ls`. There are two files, `index.html` and `start.sh`.
2. Run `cat start.sh`. It starts a web server on port 80 that shows the files in its own folder, so both files have to be in the same folder in the image.
3. Run `nano Dockerfile`. That creates the file and opens it in `nano`, a text editor that runs in the terminal. Type these three lines:
   
       FROM busybox:1.37
       COPY . /menu/
       CMD ["sh", "/menu/start.sh"]
   
   `FROM` names the image you build on, called the base image. `COPY` copies files into your image, and the dot means everything in the folder you're building from. `CMD` sets the command a container runs when it starts. Press `Ctrl+O` and then `Enter` to save, then `Ctrl+X` to exit. You'll use `nano` in a lot of the later missions.
4. Run `docker build -t menu .` to build the image. `-t` gives it a name, and the dot tells Docker to use the files in the current folder. If it fails with `failed to read dockerfile`, run `ls` and check that the file is called exactly `Dockerfile`.
5. Run `docker images`. Your `menu` image has the tag `latest`, which Docker adds when you don't pick one.
6. Run `docker run -d -p 8080:80 menu` to start a container. You don't need a command after `menu`, because `CMD` already sets it.
7. Run `curl http://localhost:8080`. You get the menu. If you still have to change the Dockerfile, build the image again, remove this container with `docker rm -f` and its name, and start a new one. A running container keeps using the image it was started from.
8. Run `validate` to test your fix.

### After you finish mission 6

**The issue**

The page's files were there, but Docker can only start a container from an image, and it needs a Dockerfile to build one.

**The fix**

```
FROM busybox:1.37
COPY . /menu/
CMD ["sh", "/menu/start.sh"]
```

| Part | What it does |
|---|---|
| `FROM busybox:1.37` | Starts from the `busybox:1.37` image, which includes a shell and a web server |
| `COPY . /menu/` | Copies every file in the build folder to `/menu/` in the image |
| `CMD ["sh", "/menu/start.sh"]` | Sets the command a container runs when it starts. Each word is its own item in the list |

```
docker build -t menu .
docker run -d -p 8080:80 menu
```

| Part | What it does |
|---|---|
| `-t menu` | Names the image `menu` (short for `--tag`) |
| `.` | The folder with the Dockerfile and the files to copy. The dot means the current folder |

**Note**

An image holds a copy of your files from the moment you built it. If you edit `index.html` in `/work/menu`, the page stays the same until you build again and start a new container.

**Where it happens**

Look for a file named `Dockerfile` in the main folder of almost any web project on GitHub. In a lot of teams, a service such as GitHub Actions builds a new image from it after every change to the code.

**Question:** What's the difference between `docker build` and `docker run`?

**Answer:** `docker build` follows the steps in a Dockerfile and gives you an image. `docker run` creates a container from an image and starts it.

**You practiced**

- Writing a Dockerfile.
- Editing a file with `nano`.
- Building an image and starting a container from it.

---

## 7. The API can't find the database

The API is running, but it can't connect to its database.

**Goals**

- The `api` container connects to the database by name
- `http://localhost:8080/products` lists all 3 products
- The products are still in the database

**Hints**

1. Both containers are running, but the API answers with an error when you ask it for the products. Find out where it's looking for the database.
2. Run `docker logs api` to see the address it uses, then `cat /work/shop/start-api.sh` to see where that address was set. Remember that `api` runs in a container of its own.
3. `api` looks for the database at `localhost`, which inside a container means that container itself. Remove `api` and start it again with the command from `start-api.sh`, but set `DB_HOST` to the name of the database container.

**Guide**

1. Run `docker ps`. Both `api` and `db` are running.
2. Run `curl http://localhost:8080/products`. All you get is `The products are not available right now.`
3. Run `docker logs api`. The last line says it couldn't connect to the database at `localhost:5432`, with the reason `Connection refused`.
4. Run `docker logs db`. The database is ready for connections on port 5432, so the problem is on the `api` side.
5. Run `cat /work/shop/start-api.sh`. This is the command that started `api`, and it sets `DB_HOST=localhost`. `localhost` always means the machine a program is running on. For a program in a container, that's the container.
6. Run `docker inspect api` to see all of the container's settings, and find `Networks`. It's on `shop-net`, and if you do the same for `db` you'll see it is too. Containers on the same Docker network can reach each other by name, so `api` can use `db` as the address.
7. Run `docker rm -f api`. `-f` stops the container before removing it. As in Mission 2, you can't change `-e` on a container that already exists.
8. Run `docker run -d --name api --network shop-net -p 8080:8080 -e DB_HOST=db shop-api:1.0`. It's the command from the script, with `db` instead of `localhost`.
9. Run `curl http://localhost:8080/products` again. You get the 3 products.
10. Run `validate` to test your fix.

### After you finish mission 7

**The issue**

`api` was started with `DB_HOST=localhost`. That's correct when both programs run on the same machine without containers. Inside a container, `localhost` is the container itself, so `api` looked for the database in its own container and found nothing on port 5432.

**The fix**

```
docker rm -f api
docker run -d --name api --network shop-net -p 8080:8080 -e DB_HOST=db shop-api:1.0
```

| Part | What it does |
|---|---|
| `-f` | Stops the container first if it's running (short for `--force`) |
| `--network shop-net` | Puts the container on the `shop-net` network, where `db` already is |
| `-e DB_HOST=db` | Tells `api` that the database is at `db`, the name of the database container |

**Note**

`db` has no `-p` option and doesn't need one. Containers on the same network reach each other's ports directly, and `-p` is only for requests from outside.

`start-api.sh` still has the old value unless you edited it. In real work you'd fix the script too, or the next person to run it gets the same error.

**Where it happens**

Node, Django and Rails projects usually keep the database address in a settings file such as `.env`, and on a laptop it says `localhost:5432`. That file gets copied into the container unchanged.

**Question:** Why shouldn't you use a container's IP address to connect to it?

**Answer:** Because it changes. Docker can give a container a different IP address each time it's started or replaced. The name stays the same, and on a network you create, Docker translates that name to the current address.

**You practiced**

- Reading a container's settings with `docker inspect`.
- Connecting two containers over a Docker network.
- Replacing a container to change one of its settings.

---

## 8. Where did my data go?

The guestbook was updated, and now all 12 entries are gone. Get them back.

**Goals**

- Version 2.0 of the guestbook loads on port 8080
- All 12 entries are on the page
- The entries are saved in a named volume

**Hints**

1. The new container never had those entries. The old one kept them in its own files, so check whether it still exists.
2. Run `docker ps -a` to see stopped containers too, then run `docker logs` on both guestbook containers. Each log says which file the entries are in and how many there are.
3. The stopped `guestbook-old` container still has every entry in `/data/entries.txt`. Copy that file out with `docker cp`. Then replace `guestbook` with a new container that has a volume connected to `/data` (that's the `-v` option), and copy the file into it.

**Guide**

1. Run `docker ps -a`. `guestbook` is running, and the old container is still there as `guestbook-old`, stopped.
2. Run `docker logs guestbook-old`. It started with 12 entries in `/data/entries.txt`.
3. Run `docker logs guestbook`. This one started with 0, because a new container doesn't get the old one's files. It made its own empty `/data/entries.txt`.
4. Run `cd /work`, then `docker cp guestbook-old:/data/entries.txt .` to copy the file out of the old container. Run `cat entries.txt` and check that all 12 entries are in it.
5. Run `docker rm -f guestbook`. You can't connect a volume to a container that already exists, so this one has to be replaced. It has no entries to lose.
6. Run `docker run -d --name guestbook -p 8080:80 -v guestbook-data:/data guestbook:2.0`. A volume is a folder that Docker stores outside of any container, so it's still there after the container is removed. `-v` connects one named `guestbook-data` to `/data`, where the guestbook keeps its entries.
7. Run `docker cp entries.txt guestbook:/data/` to copy the entries into the volume.
8. Run `curl http://localhost:8080`. All 12 entries are back.
9. To see the volume do its job, run the same `docker rm -f` and `docker run` commands again, then the same `curl`. The entries are still there, and you didn't have to copy anything.
10. Run `validate` to test your fix.

### After you finish mission 8

**The issue**

The guestbook saves its entries in `/data/entries.txt`, and that file was stored inside the old container. The new container started with an empty one. You could only get the entries back because the old container hadn't been removed yet.

**The fix**

```
docker cp guestbook-old:/data/entries.txt .
docker rm -f guestbook
docker run -d --name guestbook -p 8080:80 -v guestbook-data:/data guestbook:2.0
docker cp entries.txt guestbook:/data/
```

| Part | What it does |
|---|---|
| `docker cp` | Copies files into or out of a container, even a stopped one |
| `guestbook-old:/data/entries.txt` | A file in a container, written as the container's name, a colon and the path |
| `-v guestbook-data:/data` | Connects the volume `guestbook-data` to the container's `/data` folder (short for `--volume`) |

**Note**

Removing a container never removes a volume that has a name. To delete it, you have to run `docker volume rm guestbook-data` yourself. `docker volume ls` lists all of them.

The part of `-v` before the colon can also be the path of a folder outside the container, like `-v /work/photos:/photos`. The container then uses that folder directly. That's called a bind mount.

**Where it happens**

A new Django project keeps its database in a single file, `db.sqlite3`, right next to the code. Run it in a container without a volume and every new version starts without the data people added.

**Question:** What happens to the data in a container when you stop it, and when you remove it?

**Answer:** Stopping a container keeps its files, and they're still there when you start it again. Removing it deletes every file that was written in it. Data in a volume with a name survives both.

**You practiced**

- Copying files out of a stopped container and into a running one.
- Keeping a container's data in a volume.
- Replacing a container without losing its data.

---

## 9. This build takes 11 minutes

Change one page of the handbook and the build installs every package all over again. The Dockerfile is in `/work/handbook`.

**Goals**

- The `handbook` image still works
- Changing a page doesn't install the packages again

**Hints**

1. The packages get installed again even though only a page changed. Look at the order of the steps in the Dockerfile.
2. Go to `/work/handbook` and run `docker build -t handbook .`, then change some text in `pages/index.html` and run the same build again. The first step that isn't marked `CACHED` is where the trouble starts. Check which files that step copies.
3. `COPY . /handbook/` copies the pages before the packages are installed, so one changed page makes Docker repeat both steps. Before the `RUN` step, copy only `install.sh` and `packages.txt`, because that's all the install needs. Copy everything else after `RUN`, then build again.

**Guide**

1. Run `cd /work/handbook`, then `cat Dockerfile`. `COPY` copies every file into the image. Then `RUN`, which runs a command during the build, installs the packages.
2. Run `docker build -t handbook .`. The `RUN` step takes about 20 seconds.
3. Run the same command again. This time `COPY` and `RUN` are marked `CACHED`. Docker saves the result of each step in the build cache and reuses it if nothing changed.
4. Run `nano pages/index.html`, change `9:00` to `8:30`, then save and exit.
5. Run `docker build -t handbook .` again and you're back to waiting. A page changed, so Docker repeats the `COPY` step and every step after it, including the install.
6. Run `cat install.sh`. The only other file it reads is `packages.txt`, so the install step needs just those two.
7. Run `nano Dockerfile` and change it to this:
   
       FROM busybox:1.37
       COPY install.sh packages.txt /handbook/
       RUN sh /handbook/install.sh
       COPY . /handbook/
       CMD ["sh", "/handbook/start.sh"]
8. Run `docker build -t handbook .` again. The packages get installed one more time, because you changed the steps themselves.
9. Change the time in `pages/index.html` again and build once more. The `RUN` step says `CACHED`, and the build takes a few seconds.
10. Run `validate` to test your fix.

### After you finish mission 9

**The issue**

The Dockerfile copied everything into the image before it installed the packages. Any change to a page changed the result of that `COPY` step, so Docker repeated it and every step after it, including the slow one.

**The fix**

```
FROM busybox:1.37
COPY install.sh packages.txt /handbook/
RUN sh /handbook/install.sh
COPY . /handbook/
CMD ["sh", "/handbook/start.sh"]
```

| Part | What it does |
|---|---|
| `COPY install.sh packages.txt /handbook/` | Copies only the two files the install needs |
| `RUN sh /handbook/install.sh` | Runs during the build. Docker only repeats it when one of those two files changes, or a step before it |
| `COPY . /handbook/` | Copies everything else, so a changed page only repeats the steps from here on |

**Note**

Docker checks the two kinds of step differently. For `COPY`, it compares the contents of the files with the last build. For `RUN`, it only looks at the command and the steps before it.

**Where it happens**

In a Node.js project, copying all the code before `npm install` means every small change downloads all the packages again. That's why most Node Dockerfiles copy `package.json` and `package-lock.json` first, run the install, and copy the code last.

**Question:** In what order should you put the steps in a Dockerfile?

**Answer:** Put the steps that rarely change first and the ones that change all the time last. Docker repeats everything after the first changed step, so the later that is, the less it has to redo.

**You practiced**

- Reading `docker build` output to see which steps get repeated.
- Ordering Dockerfile steps so Docker can use the build cache.

---

## 10. Works on my machine

The price list on port 8080 is down. Another container runs the same image on port 8081, and that one works. Fix the image in `/work/prices` and build it as `prices:1.1`.

**Goals**

- The `prices:1.1` image has every file it needs
- Port 8080 runs `prices:1.1` and only uses files from the image
- Port 8080 shows the same prices as port 8081
- Port 8081 still works

**Hints**

1. Both containers come from the same image, so the difference is in how they were started. Find out why the one for port 8080 stops, then compare the two.
2. Run `docker logs prices` to read the error. Then run `docker inspect` on both containers and compare `Mounts` and `Env`.
3. `prices-dev` works because it uses the `/work/prices` folder and has a `CURRENCY` setting. The image itself only contains `start.sh`. Change the `COPY` step in the Dockerfile to copy all the files, and build the image as `prices:1.1`. Then replace `prices` with a container from that image, with the same `CURRENCY` value as `prices-dev`.

**Guide**

1. Run `docker ps -a`. Both containers were made from `prices:1.0`, but `prices` has the status `Exited (1)`.
2. Run `docker logs prices`. The program can't open `/prices/header.html`.
3. Run `cd /work/prices`, then `ls` and `cat Dockerfile`. The folder has `header.html` and `prices.csv`, but the `COPY` step only copies `start.sh` into the image.
4. Run `docker inspect prices-dev` and look for `Mounts`. The `/work/prices` folder is connected to `/prices` in the container. That's the bind mount from the end of Mission 8, and it's how `prices-dev` gets the files the image doesn't have.
5. Find `Env` in the same output. It has `CURRENCY=CAD`. Run `docker inspect prices` and you'll see neither the mount nor the setting.
6. Run `nano Dockerfile` and change the `COPY` step, so the file looks like this:
   
       FROM busybox:1.37
       COPY . /prices/
       CMD ["sh", "/prices/start.sh"]
7. Run `docker build -t prices:1.1 .` to build the fixed image.
8. Run `docker rm -f prices`, then `docker run -d --name prices -p 8080:80 -e CURRENCY=CAD prices:1.1`. This one gets all its files from the image.
9. Run `curl http://localhost:8080` and `curl http://localhost:8081`. Both print the same price list.
10. Run `validate` to test your fix.

### After you finish mission 10

**The issue**

The Dockerfile only copied `start.sh`, so the `prices:1.0` image had no `header.html` and no `prices.csv`. You couldn't tell from `prices-dev`, because it read those files straight from `/work/prices` through a bind mount. It was also started with `CURRENCY=CAD`, and `prices` wasn't.

**The fix**

```
FROM busybox:1.37
COPY . /prices/
CMD ["sh", "/prices/start.sh"]
```

```
docker build -t prices:1.1 .
docker rm -f prices
docker run -d --name prices -p 8080:80 -e CURRENCY=CAD prices:1.1
```

| Part | What it does |
|---|---|
| `-t prices:1.1` | Names the image `prices` and gives it the tag `1.1`, so `1.0` stays as it was |

**Note**

Bind mounts are great while you're writing a program, because the container sees every file change without a new build. Before you release an image, start a container from it without the mount and check that it still works.

**Where it happens**

Compose files for development often mount the whole project folder with `.:/app`. Add a file, forget to copy it in the Dockerfile, and everything works on your machine for weeks. The first time you find out is when the image runs somewhere else.

**Question:** A container works on a developer's computer, but a container from the same image fails on the server. What do you compare?

**Answer:** Read the failing container's log first. Then run `docker inspect` on both and compare the mounted folders and the settings passed with `-e`. Check the networks and the image version too.

**You practiced**

- Comparing two containers made from the same image.
- Fixing a Dockerfile and building a new version of an image.
- Replacing a container and giving it the right settings.

---

## 11. One command to start it all

The shop is down. Bring it back up with Docker Compose. The old start commands are in `/work/shop/README.md`.

**Goals**

- `/work/shop` has a Compose file for the web, API and database containers
- Compose started all three containers
- The shop page on port 80 lists the products

**Hints**

1. Docker Compose starts several containers from one file, called `compose.yaml`. You have to write that file. Everything that goes in it is in the README in `/work/shop`, where each `docker run` command becomes one service.
2. Run `cat /work/shop/README.md` and look at the image name, the `-e` option and the `-p` option of each `docker run` command. Then run `docker ps`, because the old containers are still there and one of them has port 80.
   
   Here's a Compose file with one service named `blog`. The spaces at the start of a line show what belongs together.
   
       services:
         blog:
           image: blog-page
           environment:
             LANGUAGE: en
           ports:
             - "8080:80"
3. Remove the old containers first with `docker stop` and `docker rm`, because the old `web` has port 80. Then write `/work/shop/compose.yaml` with the services `web`, `api` and `db`. They all need `image`, `web` and `api` need `environment`, and only `web` needs `ports`. Start everything with `docker compose up` and the `-d` option.

**Guide**

1. Run `cd /work/shop`, then `cat README.md`. It lists the image and the options for each container.
2. Run `docker ps`. `web`, `api` and `db` were all started by hand, and `web` has port 80. It's the same conflict as in Mission 4, so they have to go first.
3. Run `docker stop web api db`, then `docker rm web api db`. You won't lose the products, because they're part of the `shop-db` image.
4. Run `nano compose.yaml` and type this in. Use spaces at the start of the lines, because Compose doesn't accept tabs.
   
       services:
         web:
           image: shop-web
           environment:
             API_HOST: api
           ports:
             - "80:80"
         api:
           image: shop-api
           environment:
             DB_HOST: db
         db:
           image: shop-db
   
   Each service describes one container. `environment` sets the same variables as `-e`, and `ports` does the same thing as `-p`.
5. Run `docker compose up -d`. Compose creates a container for each service, plus a network where they find each other by service name. If you get an error with a line number, compare the spaces in that line with the text above.
6. Run `docker compose ps`. All three are up.
7. Run `curl http://localhost`. The page lists a mug, a shirt and a poster.
8. Run `docker compose down` to stop and remove all three, then `docker compose up -d` to bring them back. Those two commands replace everything in the README.
9. Run `curl http://localhost` again. The products are still listed.
10. Run `validate` to test your fix.

### After you finish mission 11

**The issue**

`api` was started without `-e DB_HOST=db`, so it didn't know which database to connect to and the page had no products. One missing option in one of three long commands was enough to break the shop.

**The fix**

```
# compose.yaml
services:
  web:
    image: shop-web
    environment:
      API_HOST: api
    ports:
      - "80:80"
  api:
    image: shop-api
    environment:
      DB_HOST: db
  db:
    image: shop-db
```

| Part | What it does |
|---|---|
| `services:` | Starts the list of containers |
| `web:` | The service's name. Other containers in the file use it to find this one |
| `environment:` | Sets variables in the container, like `-e API_HOST=api` |
| `ports:` | Publishes port 80 of the container on port 80, like `-p 80:80` |

```
docker compose up -d
```

| Part | What it does |
|---|---|
| `docker compose` | Reads `compose.yaml` in the folder you're in |
| `up` | Creates the network and the containers in the file, and starts them |

**Note**

A Compose container is named after the folder, the service and a number, like `shop-web-1`. In `docker compose` commands you use just the service name, for example `docker compose logs api`.

After you change `compose.yaml`, run `docker compose up -d` again. It only replaces the containers whose settings are different.

**Where it happens**

WordPress needs two containers, one for the site and one for its MySQL database. Leave `WORDPRESS_DB_HOST` out of a long `docker run` command and both containers can start fine, but the site only says "Error establishing a database connection".

**Question:** Why would you use Docker Compose instead of `docker run` commands?

**Answer:** One file holds the options for every container, so one command starts them all the same way every time. You can keep that file with the code and review changes to it. Compose also sets up a network where the containers find each other by service name.

**You practiced**

- Writing a Compose file.
- Turning `docker run` options into Compose settings.
- Starting and listing several containers with one command.

---

## 12. The app starts before the database

The shop is down. The app crashes right after Compose starts it. The Compose file is in `/work/shop`.

**Goals**

- The database has a health check that only passes when it's ready
- The app waits until the database is healthy
- The shop page on port 80 lists the products

**Hints**

1. The app stopped shortly after it started, but the database kept going. Put their logs side by side and look at the times.
2. Run `cd /work/shop`, then `docker compose logs -t` to see both logs with times. Compare when `app` gets its error with when `db` is ready to accept connections. Then run `cat compose.yaml` and look at `depends_on`.
3. `app` tries to connect while `db` is still reading its data files, so make it wait. The `shop-db` image has a command named `db-ready` that only succeeds when the database accepts connections. Give `db` a `healthcheck` that runs it, with enough retries to keep failing for longer than 10 seconds. Then change `depends_on` in `app` to wait for `db` with the condition `service_healthy`.

**Guide**

1. Run `cd /work/shop`, then `docker compose ps -a`. `shop-app-1` has the status `Exited (1)`, and `shop-db-1` is up.
2. Run `docker compose logs -t`. The `-t` option adds the time to each line. `app` got `Connection refused` and stopped, and `db` was only ready about 10 seconds later. If you don't see that second line yet, wait a few seconds and run it again.
3. Run `cat compose.yaml`. `depends_on` only has the name `db`, so Compose starts `app` as soon as the `db` container has started. It doesn't check whether the database inside is ready.
4. Run `nano compose.yaml` and change the file to this. `app` gets a longer `depends_on`, and `db` gets a `healthcheck`.
   
       services:
         app:
           image: shop-app
           environment:
             DB_HOST: db
           ports:
             - "80:80"
           depends_on:
             db:
               condition: service_healthy
   
         db:
           image: shop-db
           healthcheck:
             test: ["CMD", "db-ready"]
             interval: 2s
             retries: 15
   
   A health check is a command that Docker keeps running inside a container at a fixed interval. `db-ready` ends with exit code 0 when the database accepts connections, and that's when Docker marks the container as `healthy`.
5. Run `docker compose down` to remove both containers, so they start from scratch.
6. Run `docker compose up -d`. It takes more than 10 seconds now, because Compose waits for `db` to be healthy before it starts `app`.
7. Run `docker compose ps`. Both containers are up, and the status of `shop-db-1` includes `(healthy)`.
8. Run `curl http://localhost`. The page lists the products.
9. Run `validate` to test your fix.

### After you finish mission 12

**The issue**

`db` needs about 10 seconds before it accepts connections. `app` started right after the `db` container, got `Connection refused` and stopped. Running `docker compose up -d` a second time would've worked, but only because `db` is ready by then.

**The fix**

```
# The lines to change in compose.yaml
services:
  app:
    depends_on:
      db:
        condition: service_healthy
  db:
    healthcheck:
      test: ["CMD", "db-ready"]
      interval: 2s
      retries: 15
```

| Part | What it does |
|---|---|
| `condition: service_healthy` | Waits until the health check of `db` passes, not just until the container has started |
| `test:` | The command Docker runs inside the container. `CMD` means the rest of the list is the command |
| `interval: 2s` | Runs the check every 2 seconds instead of every 30 |
| `retries: 15` | Marks the container as `unhealthy` after 15 failed checks in a row instead of 3 |

**Note**

Don't leave out `retries`. With a 2-second interval and the default of 3 retries, `db` would be `unhealthy` after about 6 seconds. Compose would give up with `dependency failed to start`, and `app` would never start.

`depends_on` only matters while Compose is starting things. If the database restarts later, the app has to reconnect by itself.

**Where it happens**

Postgres sets up its files the first time it starts, which takes a few seconds. In automated tests every start is a first start, so the tests fail now and then and pass when you run them again. Postgres comes with a command for this health check, `pg_isready`.

**Question:** Why isn't `depends_on` with only a service name enough to make an app wait for its database?

**Answer:** It only waits for the container to start, and the database inside still needs time before it accepts connections. Give the database a health check and use `condition: service_healthy` in `depends_on`, so the app waits until that check passes.

**You practiced**

- Reading the logs of several containers together.
- Adding a health check to a service.
- Making one service wait until another one's ready.

---

## 13. The 2 GB hello world

The image for one small page is 72 MB, and that's way too big. The Dockerfile is in `/work/hello`.

**Goals**

- The `hello` image is smaller than 10 MB
- The Dockerfile still makes the page with `build-page`
- The page loads on port 80 from the new image

**Hints**

1. The image is almost as big as the one it was built from. Look at the image sizes, and at what the Dockerfile starts from.
2. Run `docker images`, then `docker history hello` to see how big each layer is. After that, run `cat /work/hello/Dockerfile`. Which files does the container need when it runs, and which ones only help build the page?
3. There's only one stage in the Dockerfile, so the build tools end up in the finished image. Name the first `FROM` with `AS` and add a second stage that starts from `busybox:1.37`. In that one, use `COPY --from` to get `/www` from the first stage, and add `start.sh` and `CMD`. Then build `hello` again and replace the container.

**Guide**

1. Run `docker images`. `hello` and `build-tools` both use about 72 MB, and `busybox` uses less than 3. Real images like this often reach 1 or 2 GB. These are smaller so they don't fill your disk.
2. Run `docker history hello` to list the image's layers, with the newest at the top. Every Dockerfile step that adds or changes files makes a new layer. The page and `start.sh` only take a few kB each, and the layer with `install-tools` takes about 60 MB.
3. Run `cd /work/hello`, then `cat Dockerfile`. It starts from `build-tools:1.4`, so the finished image includes all the tools. Only `build-page` uses them, to turn `page.txt` into a web page.
4. Run `nano Dockerfile` and change the file to this.
   
       FROM build-tools:1.4 AS build
       COPY page.txt /src/page.txt
       RUN build-page /src/page.txt /www/index.html
   
       FROM busybox:1.37
       COPY --from=build /www /www
       COPY start.sh /start.sh
       CMD ["sh", "/start.sh"]
   
   Each `FROM` starts a new stage, and `AS build` names the first one. Only the last stage becomes your image. `COPY --from=build` takes the finished page from the first stage and leaves the tools behind. The web server that `start.sh` runs is included in `busybox:1.37`.
5. Run `docker build -t hello .`, then `docker images`. `hello` is down to less than 3 MB.
6. Run `docker stop hello`, then `docker rm hello`. The container is still running from the old image, so you have to replace it.
7. Run `docker run -d --name hello -p 80:80 hello`.
8. Run `curl http://localhost`. It still says `Hello, world`.
9. Run `validate` to test your fix.

### After you finish mission 13

**The issue**

The Dockerfile had one stage, and it started from `build-tools:1.4`, so every file in that image was in `hello` too. You need the tools to build the page, but not to show it. With a second stage, only the finished page goes into an image that starts from `busybox:1.37`.

**The fix**

```
FROM build-tools:1.4 AS build
COPY page.txt /src/page.txt
RUN build-page /src/page.txt /www/index.html

FROM busybox:1.37
COPY --from=build /www /www
COPY start.sh /start.sh
CMD ["sh", "/start.sh"]
```

| Part | What it does |
|---|---|
| `AS build` | Names the first stage `build` |
| The second `FROM` | Starts a new stage. The last one becomes the image |
| `COPY --from=build /www /www` | Copies the finished page out of the `build` stage instead of your own folder |

```
docker build -t hello .
docker stop hello
docker rm hello
docker run -d --name hello -p 80:80 hello
```

**Note**

Adding `RUN rm` at the end to delete the tools doesn't make the image smaller. Each step adds a new layer, and the files are still in the layer below it.

You'll still see `build-tools` in your list of images. You need it to build `hello`, but not to run it.

**Where it happens**

The official `golang` image takes up hundreds of MB, and a small finished Go program is often around 10. Go Dockerfiles almost always have two stages for that reason, with the compiler in the first and only the program in the second.

**Question:** What is a multi-stage build, and why would you use one?

**Answer:** It's a Dockerfile with more than one `FROM`. An early stage has the tools and builds the program, and the last stage copies in only the finished files. You get a smaller image, without tools or source code the program doesn't need when it runs.

**You practiced**

- Finding out which layers make an image big.
- Writing a Dockerfile with two stages.
- Moving a running container over to a new image.

---

## 14. Stop running as root

The feedback page was shut down because it runs as `root`. Bring it back without `root`. The project is in `/work/feedback`.

**Goals**

- The app doesn't run as `root`
- The page on port 80 shows the 3 old messages
- New messages are saved in the volume

**Hints**

1. The Dockerfile never says which user runs the program, so it's `root`. Once you change the user, the program can't change some of its own files anymore. The container's logs tell you which ones.
2. Add `USER app` to the Dockerfile, build the image again and start it with `docker compose up -d`. Then read the error in `docker compose logs`. There are two places with files that `root` owns, one in the image and one in the volume.
3. `root` owns both `/app` and the volume. For `/app`, add `--chown=app` to the `COPY` line and build again. For `/data`, get the volume's name from `docker volume ls`, then start a `busybox:1.37` container with that volume and run `chown -R 1000` on the folder where you mount it.

**Guide**

1. Run `cd /work/feedback`, then `cat Dockerfile` and `cat compose.yaml`. The Dockerfile creates a user named `app` but never uses it, because there's no `USER` line. The Compose file mounts the volume `messages` at `/data`.
2. Run `nano Dockerfile`. Add `--chown=app` to the `COPY` line and put `USER app` below it, so you end up with this.
   
       FROM busybox:1.37
       RUN adduser -D -u 1000 app
       COPY --chown=app app /app
       USER app
       CMD ["sh", "/app/start.sh"]
   
   `USER app` runs the program as `app`. That user can only change files it's allowed to, so `--chown=app` makes it the owner of the files that `COPY` copies.
3. Run `docker build -t feedback .` to build the image again.
4. Run `docker compose up -d`, then `docker compose ps -a`. The container stopped with `Exited (1)`.
5. Run `docker compose logs`. The program can't write to `/data/messages.txt`. That file is in the volume and `root` created it, and building a new image doesn't touch the files in a volume.
6. Run `docker volume ls`. The volume is called `feedback_messages`, because Compose puts the project folder's name in front of `messages`.
7. Run `docker run --rm -v feedback_messages:/data busybox:1.37 ls -ln /data`. This starts a temporary container with the same volume and lists the files in it. The third column is the owner's ID, and 0 is `root`.
8. Run `docker run --rm -v feedback_messages:/data busybox:1.37 chown -R 1000 /data`. `chown` changes who owns a file, and `-R` includes everything inside the folder. You have to use the ID here, because the `busybox:1.37` image has no user named `app`.
9. Run `docker compose up -d` to start the page again.
10. Run `docker compose exec web id`. It shows the user ID 1000 and the name `app`.
11. Run `curl http://localhost`. The 3 old messages are there.
12. Run `curl -d message=Hello http://localhost` to leave a new one. You get `Thank you for your message.`
13. Run `validate` to test your fix.

### After you finish mission 14

**The issue**

Without a `USER` line in the Dockerfile, the program ran as `root`. Adding one isn't enough, because `app` also has to own the files the program changes. `COPY` gives files to `root` by default, and the old container ran as `root` when it created the file in the volume.

**The fix**

```
FROM busybox:1.37
RUN adduser -D -u 1000 app
COPY --chown=app app /app
USER app
CMD ["sh", "/app/start.sh"]
```

| Part | What it does |
|---|---|
| `--chown=app` | Makes the user `app` the owner of the copied files |
| `USER app` | Runs the program as `app`, the user that the `adduser` line creates |

```
docker build -t feedback .
docker run --rm -v feedback_messages:/data busybox:1.37 chown -R 1000 /data
docker compose up -d
```

| Part | What it does |
|---|---|
| `-v feedback_messages:/data` | Mounts the volume with the messages in a temporary container |
| `chown -R 1000` | Makes the user with ID 1000 the owner of a folder and everything in it |

**Note**

Linux stores a file's owner as an ID, not a name. `adduser` gave `app` the ID 1000 in the `feedback` image, so files owned by 1000 in the volume belong to `app`.

**Where it happens**

OpenShift doesn't run containers as `root` by default. Plenty of images that work fine on a laptop fail there with `Permission denied`, because they write to files that `root` owns.

**Question:** Why should the program in a container not run as root?

**Answer:** Whoever breaks into the program gets the rights of its user. If that's root, they can change every file in the container and in its volumes, and getting out of the container is easier too. A user without those rights limits the damage.

**You practiced**

- Setting an image's user with `USER`.
- Finding out who owns the files a program has to change.
- Changing the owner of files in an image and in a volume.

---

## 15. Deploy on a Friday

Version 2.0 of the shop can't take card payments. Go back to the last good version, and don't lose any orders. The project is in `/work/shop`.

**Goals**

- Card and invoice payments work and charge the right total
- `http://localhost/orders` lists all 8 orders with no duplicates
- The Compose file has the version that's running, and the orders are in the volume

**Hints**

1. Before you change the version, find out two things. Which older version worked without problems, and where has 2.0 been saving the new orders?
2. `cat /work/shop/deploys.log` shows how each version did. Then compare the folder that `docker logs shop-web-1` mentions with the volume in `/work/shop/compose.yaml`.
3. You want 1.4, because 1.5 charged the wrong total. Version 2.0 saves orders in `/srv/shop/orders.txt`, which only exists inside the container, and 1.4 reads `/data/orders.txt` in the volume. Copy the file out with `docker cp` first, then change the tag in `compose.yaml` and run `docker compose up -d`. Once 1.4 is up, copy the file to its place in the volume.

**Guide**

1. Run `cd /work/shop`, then `cat deploys.log`. Version 1.5 charged the wrong total and was replaced by 1.4 the same day, so 1.4 is the last one that worked.
2. Run `docker images` to check that you still have `shop:1.4`.
3. Run `cat compose.yaml`. The service `web` uses `shop:2.0`, and the volume `orders` is mounted at `/data`.
4. Run `docker logs shop-web-1`. Version 2.0 copied the 5 old orders from `/data/orders.txt`, but it saves everything in `/srv/shop/orders.txt`, which isn't in the volume. As in Mission 8, those orders are deleted if you replace the container now.
5. Run `docker cp shop-web-1:/srv/shop/orders.txt orders.txt` to copy the file out of the container.
6. Run `cat orders.txt`. Don't go on until you see all 8 orders, from 1001 to 1008.
7. Run `nano compose.yaml` and change `shop:2.0` to `shop:1.4`.
8. Run `docker compose up -d`. Compose replaces the container with one that runs version 1.4.
9. Run `curl http://localhost/orders`. You only get 5 orders, because version 1.4 reads the file in the volume.
10. Run `docker cp orders.txt shop-web-1:/data/orders.txt` to replace that file with your complete one.
11. Run `curl http://localhost/orders` again. Now you have all 8.
12. Run `curl 'http://localhost/total?item=mug&quantity=2&pay=card'` to get the total for 2 mugs paid by card. One mug costs $12, so the answer is $24. Put `invoice` in place of `card` to test the other way to pay.
13. Run `validate` to test your fix.

### After you finish mission 15

**The issue**

Version 2.0 couldn't process card payments, and it also saved the orders in `/srv/shop` while the Compose file still mounted the volume at `/data`. Every order since the deploy was only inside the container. Going back to 1.4 without copying them out first would've deleted them.

**The fix**

```
docker cp shop-web-1:/srv/shop/orders.txt orders.txt
```

```
# The lines to change in compose.yaml
services:
  web:
    image: shop:1.4
```

```
docker compose up -d
docker cp orders.txt shop-web-1:/data/orders.txt
```

**Note**

This was quick because every version has its own tag and the older images were still there. If you tag everything `latest`, the Compose file can't tell you which version to go back to.

**Where it happens**

The official `postgres` image moved its data folder in version 18, and plenty of Compose files still mount the old one, `/var/lib/postgresql/data`. Read the release notes before you change a database's version, and make a backup even if they look harmless.

**Question:** What do you check before you roll back a container to an older version?

**Answer:** Which version last worked, and whether you still have its image. Then look at the data. Find out where the current version saves it and whether the older version can read it. Anything that's only inside the container has to be copied out first, because it's deleted with the container.

**You practiced**

- Finding the last version that worked.
- Checking where a container saves its data before you replace it.
- Rolling back a service with Compose.

---

## 16. It restarts every 8 seconds

A container keeps restarting. It never stays up for long. The project is in `/work/stockroom`.

**Goals**

- The container stays running
- The page on port 8080 shows all 14 items
- The container still restarts by itself after a crash

**Hints**

1. The container starts, runs for a few seconds and stops, over and over. The program says why every time, so read its log first.
2. Run `docker logs --tail 5 stockroom` and read the line with `ERROR`. It asks whether another copy of Stockroom is using the volume. You can check that with `docker ps -a --filter volume=stockroom_stock-data`.
3. `stockroom` is the only container that uses the volume. `/data/stockroom.lock` was left there when the program was killed, and the program won't start while that file exists. Delete only that file, from a temporary `busybox:1.37` container with the `stockroom_stock-data` volume, then restart `stockroom`.

**Guide**

1. Run `docker ps -a`. You'll catch `stockroom` either `Up` for a few seconds or `Restarting (1)`. The 1 is the program's exit code, so it stopped with an error.
2. Run `docker logs --tail 5 stockroom` to see the last five lines of the log. The `ERROR` line says `/data/stockroom.lock` already exists, and asks whether another copy of Stockroom is using `/data`. If you don't see it, wait a few seconds and try again.
3. Run `docker inspect -f '{{.RestartCount}} {{.HostConfig.RestartPolicy.Name}}' stockroom`. With `-f` you only get the fields you name. The first is how many times Docker has restarted the container. The second is its restart policy, which tells Docker whether to start a container again after its program stops. Here it's `always`.
4. Run `docker events --since 2m --filter container=stockroom --filter event=start --filter event=die --format '{{.Action}}'`. This prints every start and stop from the last two minutes, then waits for new ones. Press `Ctrl+C` to get your prompt back.
5. Run `docker ps -a --filter volume=stockroom_stock-data`. `stockroom` is the only container that uses the volume, so there's no other copy.
6. Run `docker run --rm -v stockroom_stock-data:/data busybox:1.37 cat /data/stockroom.lock`. It's the temporary container trick from Mission 14, and this time it reads a file. The file names the container that made it. Compare that ID with `docker ps -a` and you'll see it's `stockroom` itself.
7. Run `docker run --rm -v stockroom_stock-data:/data busybox:1.37 rm /data/stockroom.lock` to delete the file. The stock list is in a different file, `stock.csv`.
8. Run `docker restart stockroom` so you don't have to wait for Docker's next try.
9. Run `docker ps`. This time `stockroom` stays `Up`.
10. Run `curl http://localhost:8080`. The page shows all 14 items.
11. Run `validate` to test your fix.

### After you finish mission 16

**The issue**

`/data/stockroom.lock` is a lock file. The program creates it when it starts and deletes it when it stops normally, so that two copies never change the same data. This time the program was killed before it could delete the file, and because the file is in a volume, it was still there after every restart.

Each time, the program waited 8 seconds for the file to disappear, then stopped with exit code 1. The restart policy `always` made Docker start it again.

**The fix**

```
docker run --rm -v stockroom_stock-data:/data busybox:1.37 rm /data/stockroom.lock
docker restart stockroom
```

| Part | What it does |
|---|---|
| `docker run --rm -v ...` | Starts a temporary container that can reach the volume's files |
| `docker restart` | Stops a container and starts it again |

**Note**

`docker exec` only works while a container is running, and this one was only up for a few seconds at a time. That's why you need the second container.

Always check that no other container uses the volume before you delete a lock file. If another copy is still running, both change the same data and can damage it.

Docker doubles the pause between restarts, up to one minute. Once the container has run for at least 10 seconds, the pause goes back to the start.

**Where it happens**

Rails has a famous version of this. It writes `tmp/pids/server.pid` when it starts, and if the container gets killed and the file is still there, the next start fails with "A server is already running". Many Rails images delete that file every time they start.

**Question:** A container keeps restarting. How do you find out why?

**Answer:** Read what the program says before it stops, with `docker logs`. Then get its exit code and restart count with `docker inspect`. The restart policy only repeats the failure, so you have to fix whatever makes the program stop.

**You practiced**

- Finding out why a container keeps restarting.
- Reading restart counts, exit codes and events.
- Changing a file in a volume when its container won't stay up.

---

## 17. Exit code 137

A container stops with exit code 137 and never finishes its report. The project is in `/work/sales`.

**Goals**

- The finished report is in `/work/sales/reports/2026-12-21.txt`
- The report can finish with a memory limit of 128 MB or less in `compose.yaml`

**Hints**

1. The log just ends halfway, without an error. Something outside the program stopped it, and Docker keeps the reason in the container's state.
2. Run `docker inspect -f '{{json .State}}' sales-report` and find `OOMKilled`. Then run `docker compose up -d` in `/work/sales`, with `docker stats sales-report` straight after it, and watch how close the memory use gets to the limit.
3. The job needs more than its limit of 20 MB, so the system kills it. Raise `mem_limit` in `/work/sales/compose.yaml`, but don't go over 128 MB. Run `docker compose up -d` again and give the job time to finish.

**Guide**

1. Run `cd /work/sales`, then `docker compose ps -a`. The status of `sales-report` is `Exited (137)`.
2. Run `docker logs sales-report`. The program was still loading orders when it got cut off. The last line is `Killed`.
3. Run `docker inspect -f '{{json .State}}' sales-report` and look for `"OOMKilled":true`. OOM stands for "out of memory". The container reached its memory limit, and the program was killed for it.
4. Run `cat compose.yaml`. `mem_limit` is the most memory the container can use, and it's set to `20m`, which is 20 MB. December 21 had 220,000 orders, far more than the days before it.
5. Run `docker compose up -d` to start the job again, and `docker stats sales-report` straight after it. The `MEM USAGE / LIMIT` column climbs to almost `20MiB / 20MiB`, and then the program is killed again. Press `Ctrl+C` to get your prompt back.
6. Run `nano compose.yaml` and change `mem_limit: 20m` to `mem_limit: 128m`, the highest limit this mission allows.
7. Run `docker compose up -d`, then `docker stats sales-report` straight after it. Memory use now peaks between 50 and 60 MiB. When the numbers drop to zero the job is finished, so press `Ctrl+C`.
8. Run `docker compose ps -a`. It says `Exited (0)` now, so the job finished without an error.
9. Run `cat reports/2026-12-21.txt` to read the finished report.
10. Run `validate` to test your fix.

### After you finish mission 17

**The issue**

The program keeps all of the day's orders in memory, and December 21 had more than three times as many as the day before. The container reached its limit of 20 MB, and the Linux kernel killed the program.

Exit code 137 is 128 plus 9, and 9 is the number of the `KILL` signal. That signal ends a program immediately, before it can write an error or finish the report.

**The fix**

```
# The lines to change in compose.yaml
services:
  sales-report:
    mem_limit: 128m
```

| Part | What it does |
|---|---|
| `mem_limit: 128m` | The most memory the container can use, here 128 MB |

```
docker compose up -d
```

**Note**

`docker kill` gives you exit code 137 too, and so does `docker stop` when a program doesn't stop within 10 seconds. Check `OOMKilled` before you blame memory.

With `docker run`, you set the same limit with `--memory`, for example `--memory 128m`.

**Where it happens**

Large JavaScript builds do this a lot. `npm run build` works on a laptop with 16 GB, then dies with exit code 137 on a small build machine. The output rarely mentions memory.

**Question:** A container stopped with exit code 137. What do you check first?

**Answer:** `OOMKilled`, with `docker inspect`. If it's true, the container reached its memory limit. Either the limit is too low or the program uses more memory than it should. If it's false, something else sent the `KILL` signal, for example `docker kill`.

**You practiced**

- Finding out what exit code 137 means for a container.
- Watching how much memory a container uses.
- Setting a memory limit in a Compose file.

---

## 18. Connection refused

The helpdesk page can't connect to its API, so you can't see any tickets. The project is in `/work/helpdesk`.

**Goals**

- The helpdesk page on port 8080 shows all 5 tickets
- `http://localhost:3000/tickets.json` lists all 5 tickets

**Hints**

1. Test whether the API answers from inside its own container and from the web container. If it only answers itself, look in its log for the address it listens on.
2. In `/work/helpdesk`, run `docker compose exec api wget -qO- http://127.0.0.1:3000/tickets.json`, then the same request from the other container with `docker compose exec web wget -qO- http://api:3000/tickets.json`. Then find the `Listening on` line in `docker compose logs api`.
3. `api` listens on `127.0.0.1`, which only takes connections from inside its own container. The address comes from the `HOST` variable in the image. Override it in `compose.yaml` by setting `HOST` to `0.0.0.0` in the `environment` of `api`, then run `docker compose up -d`.

**Guide**

1. Run `cd /work/helpdesk`, then `docker compose ps`. Both containers are up, and port 3000 of `api` is published.
2. Run `curl http://localhost:8080`. The page says `Connection refused`, followed by the address of the `api` container.
3. Run `curl http://localhost:3000/tickets.json`. This one fails with `Connection reset by peer`. Docker accepts the connection, but it can't pass it on to the API.
4. Run `docker compose exec api wget -qO- http://127.0.0.1:3000/tickets.json` to send the same request from inside the `api` container. You get the tickets, so the API itself works.
5. Run `docker compose exec web wget -qO- http://api:3000/tickets.json` to try it from the `web` container. You get `Connection refused` again. The name `api` was found, but nothing accepts connections at that address.
6. Run `docker compose exec api netstat -tln` to list the addresses that programs in the `api` container listen on. Port 3000 is on `127.0.0.1:3000`. You know from Mission 7 that `localhost` in a container is the container itself. `127.0.0.1` is the same thing, so a program that listens there only accepts connections from inside its own container.
7. Run `cat api/Dockerfile` to see where the address comes from. The `ENV` line sets `HOST=127.0.0.1` in the image.
8. Run `nano compose.yaml` and add these two lines to the `api` service, under its `image` line. `environment` starts right below the `i` of `image`.
   
       environment:
         HOST: 0.0.0.0
9. Run `docker compose up -d`, then `docker compose logs api`. It's listening on `0.0.0.0:3000` now, which stands for every address the container has.
10. Run `curl http://localhost:8080` and `curl http://localhost:3000/tickets.json` again. Both show the 5 open tickets.
11. Run `validate` to test your fix.

### After you finish mission 18

**The issue**

`api/Dockerfile` sets `HOST=127.0.0.1`. In a container, that address is private to the container, so nothing outside `api` could connect even though `web` is on the same network and port 3000 is published. Publishing a port sends traffic to the container's network address, and the program has to be listening there.

**The fix**

```
# The lines to change in compose.yaml
services:
  api:
    image: helpdesk-api:2.0
    environment:
      HOST: 0.0.0.0
```

| Part | What it does |
|---|---|
| `HOST: 0.0.0.0` | Makes the API listen on every address of the container, instead of the `127.0.0.1` from the image |

```
docker compose up -d
```

**Note**

You can also change `HOST` in `api/Dockerfile` and run `docker compose up -d --build`, which builds the image again and replaces the container. That's the better fix if the image is yours, because then it works everywhere.

**Where it happens**

Flask, Vite and Rails all listen on `localhost` by default during development, so other people on your Wi-Fi can't open your unfinished app. Put one in a container without changing that and you'll get `Connection reset by peer` from outside, while the same request works fine through `docker exec`.

**Question:** A container is running and its port is published, but connections to it fail. What could be wrong?

**Answer:** Check which address the program listens on. If it's only `127.0.0.1`, it doesn't accept anything from outside the container, and it has to listen on `0.0.0.0`. If the address is right, check the port. It has to match the one in the port mapping.

**You practiced**

- Testing a connection from inside a container, from another container and from outside.
- Finding out which address a program listens on.
- Overriding a setting that comes from an image.

---

## 19. No space left on device

New bookings fail with `No space left on device`. The full disk is `/mnt/docker-disk`, and the project is in `/work/cinema`.

**Goals**

- New bookings can be saved
- At least 30 MB of the disk is free
- The container with the biggest log is still running, and its log can't grow past 10 MB
- The `bookings-data` and `bookings-2025` volumes still have their files

**Hints**

1. The disk that the bookings app writes to is full, and two things take up most of it. One belongs to a container and the other is a volume.
2. Run `docker system df -v` for the size of each volume, and `du -sh /mnt/docker-disk/containers/*` for the space each container's log takes. The folder names are container IDs, so compare them with `docker ps`. For the volumes, look for a big one with 0 in the `LINKS` column.
3. Nothing uses the `import-test` volume, and the log of `scanner` has no size limit. Delete the volume first, because Docker needs some free space to create a container. Leave `bookings-2025` alone. Then add a `logging` section with the `max-size` option to `scanner` in `/work/cinema/compose.yaml`, and run `docker compose up -d`.

**Guide**

1. Run `df -h /mnt/docker-disk`. `Use%` is at `100%`.
2. Run `docker system df` to see how much space images, containers and volumes take. `RECLAIMABLE` is the part that isn't in use, and that's almost all of the 20 MB in volumes. This overview doesn't include logs.
3. Run `docker system df -v` for the details, and go to the list of volumes. `LINKS` is how many containers use a volume. Two of them have 0, `import-test` with 16 MB and `bookings-2025` with 4 MB. You have to keep `bookings-2025`, so `import-test` is the one to delete.
4. Run `du -sh /mnt/docker-disk/containers/*` to see how much space each container's folder takes. One is almost 29 MB. Run `docker ps` and match the start of the folder name with the `CONTAINER ID` column. It's `scanner`.
5. Run `docker logs --tail 5 scanner`. It writes a `DEBUG` line for every ticket. Docker saves everything a container prints, and by default that log can grow forever.
6. Run `docker volume rm import-test`. This comes first because Docker can't create a container on a full disk. You get 15 MB back.
7. Run `cd /work/cinema`, then `nano compose.yaml`. Add these lines to the `scanner` service, under its `container_name` line and lined up with it.
   
       logging:
         driver: json-file
         options:
           max-size: 5m
           max-file: "2"
8. Run `docker compose up -d`. Compose replaces the `scanner` container, and the old container's log is deleted with it.
9. Run `df -h /mnt/docker-disk` again. More than 30 MB is available.
10. Run `curl -d test http://localhost:8080/cgi-bin/book` to make a test booking. You get `The booking is saved.`
11. Run `validate` to test your fix.

### After you finish mission 19

**The issue**

Docker saves everything a container prints in a log file, and by default that file has no size limit. `scanner` prints a line for every ticket, and its log grew until the disk was full. An unused volume, `import-test`, took up another 16 MB. `bookings` writes to the same disk, so it couldn't save anything new.

**The fix**

```
docker volume rm import-test
```

| Part | What it does |
|---|---|
| `docker volume rm` | Deletes a volume and all the files in it |

```
# The lines to change in compose.yaml
services:
  scanner:
    image: scanner:1.9
    container_name: scanner
    logging:
      driver: json-file
      options:
        max-size: 5m
        max-file: "2"
```

| Part | What it does |
|---|---|
| `driver: json-file` | Saves the log in a file, which is also what Docker does by default |
| `max-size: 5m` | Starts a new log file when the current one reaches 5 MB |
| `max-file: "2"` | Keeps two log files and deletes the oldest, so the log never uses more than about 10 MB |

```
docker compose up -d
```

**Note**

Docker only picks up new log settings when it creates a container, so `docker restart` won't do it.

Be careful with `docker volume prune -a`. It deletes every volume that no container uses, and here that includes `bookings-2025`. List the unused volumes before you run it.

**Where it happens**

On a normal Linux machine these logs are in `/var/lib/docker/containers`. It takes months for one to fill the disk, and then everything on that disk fails at the same time. The container that caused it often looks fine.

**Question:** The disk of a Docker server is full. Where do you look?

**Answer:** Start with `df -h` to see which disk is full, then `docker system df` for the space that images, containers and volumes use. That doesn't include log sizes, so check `/var/lib/docker/containers` as well. Set `max-size` and `max-file` so your logs can't grow forever.

**You practiced**

- Finding out what's filling the disk that Docker uses.
- Deleting a volume that nothing uses anymore.
- Limiting the size of a container's log.

---

## 20. Everything is down

The market site is down, and there's more than one thing wrong with it. The project is in `/work/market`.

**Goals**

- The database, API and web containers are running, and the database and API are healthy
- The page on port 8080 shows all 26 products
- The database has a memory limit of 128 MB or less

**Hints**

1. The web container waits for the API, and the API waits for the database, so start with the database. After each fix, start the project in `/work/market` again and look at the first container that still has a problem. You've seen most of these faults in earlier missions.
2. Run `docker compose ps -a` to find the container that failed, then use `docker compose logs` with its service name and `docker inspect` on the container. Compare what you find with `compose.yaml`. If a port is taken, `docker ps` shows which container has it. Once the page loads without products, run `docker volume ls` and check which volume `db` uses.
3. There are five faults. The memory limit of `db` is too low for its 40 MB cache. `DB_HOST` has to be the name of the database service, `db`. The `maintenance-page` container still has port 8080, so remove it. `LISTEN_ADDRESS` has to be `0.0.0.0`, or `web` can't connect to `api`. The products are in the `market-db` volume, but `db` uses a new, empty one, so set `name` and `external` for the volume at the bottom of `compose.yaml`.

**Guide**

1. Run `cd /work/market`, then `docker compose ps -a`. `db` has the status `Exited (137)`. The other two are only `Created`, because they're waiting for `db`.
2. Run `docker compose logs db`. It ends after `Reserving 40 MB of memory for the cache`. You know 137 from Mission 17, so run `docker inspect -f '{{.State.OOMKilled}}' market-db-1`. It prints `true`.
3. Run `nano compose.yaml` and change `mem_limit: 16m` to `mem_limit: 128m`.
4. Run `docker compose up -d`. After some seconds it ends with `dependency failed to start`, and now it names `market-api-1`.
5. Run `docker compose logs api`. It can't connect to `database:5432`, and `bad address` means that name doesn't exist. In `compose.yaml` the service is called `db`.
6. Change `DB_HOST` to `db` in `compose.yaml`, and run `docker compose up -d` again. `api` becomes healthy, but now `web` can't start. The error says `Bind for 0.0.0.0:8080 failed`, the same port conflict as in Mission 4.
7. Run `docker ps`. The `maintenance-page` container has port 8080. It only shows a message that the site is moving, so remove it with `docker rm -f maintenance-page`. Then run `docker compose up -d` again, and everything starts.
8. Run `curl http://localhost:8080`. The page says `Connection refused`. Run `docker compose logs api` and you'll see `Listening on 127.0.0.1:3000`, the fault from Mission 18. The health check runs inside the container, so `api` still counts as healthy.
9. Change `LISTEN_ADDRESS` to `0.0.0.0` in `compose.yaml`, and run `docker compose up -d` again. Then run `curl http://localhost:8080`. The page loads, but it says `0 products`.
10. Run `docker volume ls`. Compose created `market_market-data` for this project, and that's the one `db` uses. Look in the other one with `docker run --rm -v market-db:/data busybox:1.37 cat /data/products.csv`. It has the 26 products.
11. At the bottom of `compose.yaml`, add these two lines under `market-data:`. Start them with four spaces.
   
       name: market-db
       external: true
   
   `name` is the volume's real name, and `external` tells Compose that it already exists.
12. Run `docker compose up -d`. Compose replaces the `db` container. It also warns that it's leaving the old `market_market-data` volume alone. You can ignore that, because the volume is empty.
13. Run `curl http://localhost:8080`. The page shows 26 products.
14. Run `validate` to test your fix.

### After you finish mission 20

**The issue**

The `market` project had five faults, and most of them only showed up once you'd fixed the one before.

- `db` needs 40 MB for its cache but had a memory limit of 16 MB, so it was killed.
- `api` looked for the database under the name `database`. The service is called `db`.
- The `maintenance-page` container still had port 8080, so `web` couldn't start.
- `api` only listened on `127.0.0.1`, so `web` couldn't connect to it.
- `db` used a new, empty volume. The products were in `market-db`.

**The fix**

```
# The lines to change in compose.yaml
services:
  api:
    environment:
      DB_HOST: db
      LISTEN_ADDRESS: 0.0.0.0
  db:
    mem_limit: 128m
volumes:
  market-data:
    name: market-db
    external: true
```

| Part | What it does |
|---|---|
| `name: market-db` | The volume's real name |
| `external: true` | Tells Compose that the volume already exists, so it doesn't create it or delete it |

```
docker rm -f maintenance-page
docker compose up -d
```

**Note**

A health check only tests what its command tests. The one for `api` connects from inside the container, so it passes even when other containers can't connect.

Compose puts the project name in front of every volume it creates. That's how `market-data` in the file turned into `market_market-data`.

**Where it happens**

Moving a Compose project to a new machine is a good way to end up here. The `compose.yaml` gets copied, while the volumes, the `.env` file and the containers already running on that machine are easy to forget. It's normal to fix one error and get a different one.

**Question:** A Compose project has several containers and nothing works. Where do you start?

**Answer:** With the container that the others depend on. Find it with `docker compose ps -a`, then read its log and check its state. Fix one problem and run `docker compose up -d` again. A different error usually means that fix worked and you've reached the next problem.

**You practiced**

- Working through several faults in one Compose project.
- Using logs, container states and `docker inspect` to find the cause of each one.

---


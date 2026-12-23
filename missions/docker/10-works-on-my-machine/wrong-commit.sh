#!/usr/bin/env bash
# Saves the developer's container as an image. That leaves out the mounted folder.
docker commit prices-dev prices:1.1
docker rm prices
docker run -d --name prices -p 8080:80 -e CURRENCY=CAD prices:1.1

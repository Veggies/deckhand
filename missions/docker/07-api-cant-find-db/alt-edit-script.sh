#!/usr/bin/env bash
# Changes the script and runs it again.
sed -i 's/DB_HOST=localhost/DB_HOST=db/' /work/shop/start-api.sh
docker stop api && docker rm api
sh /work/shop/start-api.sh

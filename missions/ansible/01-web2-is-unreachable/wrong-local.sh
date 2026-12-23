#!/usr/bin/env bash
# Everything answers, but it is the player's own machine that answers.
printf 'web[1:3] ansible_connection=local\n' > /work/inventory.ini

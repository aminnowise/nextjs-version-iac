#!/usr/bin/env sh
# Prints {"ip": "<address>"} for a kind node on the "kind" Docker network, as the external data source expects.
set -eu
ip=$(docker inspect -f '{{ (index .NetworkSettings.Networks "kind").IPAddress }}' "$1")
printf '{"ip":"%s"}\n' "$ip"

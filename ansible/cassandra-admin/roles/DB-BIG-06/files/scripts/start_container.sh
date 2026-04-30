#!/bin/bash

docker container start cassandra01 cassandra02 cassandra03

## let the container keep running
while true; do sleep 5; done
;;

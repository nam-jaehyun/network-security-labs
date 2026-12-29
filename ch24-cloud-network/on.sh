#!/bin/bash
# 이름으로 고른 서버에서 명령을 실행한다. usage: ./on.sh web curl -s http://10.20.2.10:8080/
n=$1; shift; exec sudo ip netns exec "$n" "$@"

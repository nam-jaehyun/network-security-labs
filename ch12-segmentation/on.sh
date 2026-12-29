#!/bin/bash
# 이름으로 고른 기기에서 명령을 실행한다. usage: ./on.sh office ping -c 1 172.16.20.254
n=$1; shift; exec sudo ip netns exec "$n" "$@"

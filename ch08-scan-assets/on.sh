#!/bin/bash
# 지정한 호스트에서 명령을 실행한다. usage: ./on.sh audit nmap -n -sn 172.16.10.0/24
n=$1; shift; exec sudo ip netns exec "$n" "$@"

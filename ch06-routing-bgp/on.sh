#!/bin/bash
# 이름으로 지정한 라우터에서 명령을 실행한다. usage: ./on.sh user ip route
n=$1; shift; exec sudo ip netns exec "$n" "$@"

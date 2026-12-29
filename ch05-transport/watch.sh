#!/bin/bash
# 한 호스트에서 패킷을 캡처하면서 다른 호스트에서 명령 하나를 실행한다. usage: ./watch.sh <캡처할 호스트> '<필터>' <실행할 호스트> <명령…>
at=$1; f=$2; from=$3; shift 3
sudo timeout 4 ip netns exec $at tcpdump -l -nn -t -i eth0 "$f" 2>/dev/null & sleep 1
./on.sh $from "$@" >/dev/null 2>&1; wait

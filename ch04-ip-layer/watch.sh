#!/bin/bash
# 지정한 기기에서 패킷을 캡처하면서 명령 하나를 실행한다. V=-v를 앞에 붙이면 IP 헤더까지 표시한다.
# usage: ./watch.sh <캡처할 기기> '<필터>' <실행할 기기> <명령…>
at=$1; f=$2; from=$3; shift 3
sudo timeout 4 ip netns exec $at tcpdump $V -l -nn -t -i eth0 "$f" 2>/dev/null & sleep 1
./on.sh $from "$@" >/dev/null 2>&1; wait

#!/bin/bash
# 고른 기기에서 패킷을 캡처하며 명령 하나를 실행한다. usage: ./watch.sh <캡처할 기기> '<필터>' <실행할 기기> <명령…>
# 앞에 OPT=-qA를 붙이면 패킷의 내용까지 문자로 보여 준다
at=$1; f=$2; from=$3; shift 3
sudo timeout 4 ip netns exec $at tcpdump $OPT -l -nn -t -i eth0 "$f" 2>/dev/null & sleep 1
./on.sh $from "$@" >/dev/null 2>&1; wait

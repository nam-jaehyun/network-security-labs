#!/bin/bash
# 방화벽의 차단 로그(nflog 1번 그룹)를 보면서 명령을 실행한다. usage: ./drops.sh <호스트> <명령…>
sudo timeout 4 ip netns exec fw tcpdump -l -nn -t -i nflog:1 2>/dev/null | cut -c1-90 & sleep 1; ./on.sh "$@" >/dev/null 2>&1; wait

#!/bin/bash
# 라우터가 edge로 가는 패킷을 모두 버린다(통신사의 블랙홀 라우팅과 같은 효과). usage: ./blackhole.sh on|off
if [ "$1" = on ]; then ./on.sh rt ip route add blackhole 198.51.100.10/32; echo "198.51.100.10으로 가는 패킷을 모두 버린다"
else ./on.sh rt ip route del blackhole 198.51.100.10/32; echo "블랙홀 경로를 지웠다"; fi

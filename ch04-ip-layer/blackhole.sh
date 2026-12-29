#!/bin/bash
# 라우터가 ICMP 오류(Fragmentation Needed 포함)를 보내지 못하게 한다. 잘못된 설정의 예다. usage: ./blackhole.sh on|off
if [ "$1" = on ]; then ./on.sh rt nft 'add table inet hole; add chain inet hole out { type filter hook output priority 0; }; add rule inet hole out icmp type destination-unreachable drop'; echo "ICMP 오류 메시지를 차단했다"
else ./on.sh rt nft delete table inet hole; echo "차단 규칙을 지웠다"; fi

#!/bin/bash
# 접속 하나가 어느 규칙과 일치하는지 추적한다. usage: ./trace.sh <출발지 호스트> <목적지 주소> <포트>
./on.sh fw nft "add table inet t; add chain inet t p { type filter hook prerouting priority -350; }; add rule inet t p ip daddr $2 tcp dport $3 tcp flags & (syn|ack) == syn meta nftrace set 1"
sudo timeout 3 ip netns exec fw nft monitor trace > /tmp/ns11-trace 2>/dev/null & sleep 1; ./on.sh $1 nc -z -w 1 $2 $3 >/dev/null 2>&1; wait; ./on.sh fw nft delete table inet t
grep -E 'inet filter' /tmp/ns11-trace | grep -vE ' packet:' | sed -E 's/^trace id [0-9a-f]+ //' | awk '!s[$0]++' | head -${4:-6}

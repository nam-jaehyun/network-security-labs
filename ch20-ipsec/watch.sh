#!/bin/bash
# 인터넷(inet)에서 지나가는 패킷을 보며 명령을 실행한다. usage: sudo ./watch.sh <실행할 기기> <명령 …>
n=$1; shift; ip netns exec inet timeout 6 tcpdump --immediate-mode -lnni wan1 -q 'not arp' 2>/dev/null > /var/tmp/ns20/w.txt & sleep 0.8; ip netns exec $n "$@" | grep -vE "^$|^PING|^---|^rtt"; sleep 0.8; pkill -P $! 2>/dev/null; kill $! 2>/dev/null; wait 2>/dev/null; echo "-- 인터넷에서 본 것"; cut -c1-120 /var/tmp/ns20/w.txt | sed -E 's/^([0-9:]+)\.[0-9]+ IP /\1 /' | head -${LINES_MAX:-6}

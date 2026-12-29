#!/bin/bash
# 인터넷 구간(inet)의 패킷을 캡처하면서 명령을 실행한다. usage: sudo ./watch.sh <실행할 기기> <명령 …>
n=$1; shift; ip netns exec inet timeout 4 tcpdump --immediate-mode -lnni office -q 'not arp' 2>/dev/null > /opt/ns21/w.txt & sleep 0.8; ip netns exec $n "$@"; wait; echo "-- 인터넷 구간에서 캡처한 패킷"; cut -c1-120 /opt/ns21/w.txt | sed -E 's/^([0-9:]+)\.[0-9]+ IP /\1 /' | head -6

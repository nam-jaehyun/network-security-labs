#!/bin/bash
# AP와 RADIUS 서버 사이의 패킷을 캡처하면서 노트북을 접속시킨다. usage: sudo ./wire.sh <계정> <비밀번호>
cd "$(dirname "$0")"; f=/run/ns22/wire.txt; ip netns exec ap timeout 12 tcpdump --immediate-mode -vlnni eth0 'udp port 1812' > $f 2>/dev/null & sleep 0.5; ./join.sh eap "$1" "$2" | tail -1; sleep 0.5; kill $! 2>/dev/null
echo "-- AP와 RADIUS 사이: Access-Request $(grep -c 'Access-Request' $f)번, Access-Challenge $(grep -c 'Access-Challenge' $f)번"; grep 'User-Name' $f | sort -u | sed 's/^[ \t]*//'; grep -A9 -E 'Access-(Accept|Reject)' $f | grep -E 'Access-|Tunnel-Private' | sed 's/^[ \t]*//; s/, Authenticator.*//'
for i in $(ip netns exec ap iw dev | awk '/Interface wlan0\./{print $2}'); do ip netns exec ap iw dev $i station dump | grep -q Station && b=$(ip -n ap -o link show $i | grep -o 'master [^ ]*' | cut -d' ' -f2) && echo "-- AP의 브리지 $b:" $(ip -n ap -br link show master $b | awk '{print $1}'); done

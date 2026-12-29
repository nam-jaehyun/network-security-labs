#!/bin/bash
# 사용자(pc), 부하를 거는 기기(load), 웹 서버(web)를 라우터로 연결한다. web이 보내는 속도는 20Mbps로 제한한다. VM 외부와는 연결하지 않는다.
# usage: sudo ./net.sh up | down
H="rt pc load web"
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; }
[ "$1" = down ] && { down; echo "지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"
for n in $H; do ip netns add $n; ip -n $n link set lo up; ip netns exec $n sysctl -qw net.ipv6.conf.all.disable_ipv6=1; done; ip netns exec rt sysctl -qw net.ipv4.ip_forward=1
a() { ip link add $1 netns rt type veth peer name eth0 netns $1; ip -n rt addr add $3/24 dev $1; ip -n rt link set $1 up; ip -n $1 addr add $2/24 dev eth0; ip -n $1 link set eth0 up; ip -n $1 route add default via $3; }
a pc 172.16.20.30 172.16.20.254; a load 203.0.113.50 203.0.113.254; a web 172.16.10.10 172.16.10.254
ip netns exec web tc qdisc add dev eth0 root tbf rate 20mbit burst 32k latency 200ms
ip netns exec web setsid python3 shop.py >/dev/null 2>&1 &
sleep 1; echo "web 172.16.10.10: 워커 4개, 회선 20Mbps"

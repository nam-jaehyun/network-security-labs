#!/bin/bash
# 정상 사용자(pc), 부하 호스트(load), 앞단 프록시(edge), 원본 서버(web)를 라우터로 연결한다. VM 외부와는 연결하지 않는다.
# usage: sudo ./net.sh up | down
H="rt pc load edge web"
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; rm -rf /run/ns10; }
[ "$1" = down ] && { down; echo "지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"
for n in $H; do ip netns add $n; ip -n $n link set lo up; ip netns exec $n sysctl -qw net.ipv6.conf.all.disable_ipv6=1; done; ip netns exec rt sysctl -qw net.ipv4.ip_forward=1
a() { ip link add $1 netns rt type veth peer name eth0 netns $1; ip -n rt addr add $3/24 dev $1; ip -n rt link set $1 up; ip -n $1 addr add $2/24 dev eth0; ip -n $1 link set eth0 up; ip -n $1 route add default via $3; }
a pc 172.16.20.30 172.16.20.254; a load 203.0.113.50 203.0.113.254; a edge 198.51.100.10 198.51.100.254; a web 172.16.10.10 172.16.10.254
ip netns exec web setsid python3 shop.py >/dev/null 2>&1 &
./edge.sh plain; sleep 1; echo "pc, load → edge 198.51.100.10 → web 172.16.10.10 (워커 4개)"

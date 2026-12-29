#!/bin/bash
# 외부 호스트(outsider), 라우터(rt), 웹 서버(web), 센서(sensor)를 만든다. 라우터가 웹 서버 쪽 트래픽을 센서로 복사한다. VM 외부와는 연결되지 않는다.
# usage: sudo ./net.sh up | down
H="rt outsider web sensor"
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill -9 2>/dev/null; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; rm -rf /run/ns14; }
[ "$1" = down ] && { down; echo "지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"; mkdir -p /run/ns14
for n in $H; do ip netns add $n; ip -n $n link set lo up; ip netns exec $n sysctl -qw net.ipv6.conf.all.disable_ipv6=1 net.ipv6.conf.default.disable_ipv6=1; done; ip netns exec rt sysctl -qw net.ipv4.ip_forward=1
a() { ip link add $1 netns rt type veth peer name eth0 netns $2; ip -n rt addr add $4/24 dev $1; ip -n rt link set $1 up; ip -n $2 addr add $3/24 dev eth0; ip -n $2 link set eth0 up; ip -n $2 route add default via $4; ip netns exec $2 ethtool -K eth0 tx off tso off gso off gro off >/dev/null 2>&1; ip netns exec rt ethtool -K $1 tx off tso off gso off gro off >/dev/null 2>&1; }
a ext outsider 203.0.113.50 203.0.113.254; a dmz web 172.16.10.10 172.16.10.254
ip link add span netns rt type veth peer name span0 netns sensor; ip -n rt link set span up; ip -n sensor link set span0 up promisc on       # 미러 포트: 센서의 인터페이스에는 IP 주소가 없다
for d in ingress egress; do ip netns exec rt tc qdisc replace dev dmz clsact 2>/dev/null; done
for d in ingress egress; do ip netns exec rt tc filter add dev dmz $d matchall action mirred egress mirror dev span; done
ip netns exec web setsid python3 shop.py >/dev/null 2>&1 & sleep 0.5; echo "outsider 203.0.113.50 → rt → web 172.16.10.10, 사본은 sensor로"

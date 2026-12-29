#!/bin/bash
# 라우터(rt) 하나에 외부 호스트(outsider), 서버(web), 직원 PC(pc)를 연결한다. VM 외부로는 연결되지 않는다.
# usage: sudo ./net.sh up | down
H="rt web outsider pc"
down() { for f in /run/ns5-*.pid; do [ -f $f ] && pkill -F $f 2>/dev/null; done; for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill; ip netns del $n 2>/dev/null; done; rm -f /run/ns5-*; }
[ "$1" = down ] && { down; echo "실습 네트워크를 지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down
for n in $H; do ip netns add $n; ip netns exec $n sysctl -qw net.ipv6.conf.all.disable_ipv6=1 net.ipv6.conf.default.disable_ipv6=1; ip -n $n link set lo up; done
ip netns exec rt sysctl -qw net.ipv4.ip_forward=1
a() { ip link add $1 netns rt type veth peer name eth0 netns $2; ip -n rt addr add $4/24 dev $1; ip -n rt link set $1 up
      ip -n $2 addr add $3/24 dev eth0; ip -n $2 link set eth0 up; ip -n $2 route add default via $4; }
a ext outsider 203.0.113.50 203.0.113.254; a dmz web 172.16.10.10 172.16.10.254; a lan pc 172.16.20.30 172.16.20.254
here=$(cd "$(dirname "$0")" && pwd)
ip netns exec web setsid python3 $here/shop.py >/dev/null 2>&1 &
$here/dns.sh >/dev/null
sleep 1; echo "rt(.254)  ext: outsider 203.0.113.50  dmz: web 172.16.10.10 (TCP 80, UDP 53)  lan: pc 172.16.20.30"

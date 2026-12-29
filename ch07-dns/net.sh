#!/bin/bash
# 사무실(pc, 사내 DNS 서버 ns1)과 외부의 DNS 서버(상위 존 top, 하늘마켓의 권한 서버 auth, 위조 응답을 하는 fake)를 연결한다. VM 밖과는 연결되지 않는다.
# usage: sudo ./net.sh up | down
H="rt pc ns1 top auth fake"
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; rm -rf /etc/unbound/ns7 /run/ns7; }
[ "$1" = down ] && { down; echo "실습 네트워크를 지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"; mkdir -p /run/ns7
for n in $H; do ip netns add $n; ip -n $n link set lo up; ip netns exec $n sysctl -qw net.ipv6.conf.all.disable_ipv6=1 net.ipv6.conf.default.disable_ipv6=1; done
ip netns exec rt sysctl -qw net.ipv4.ip_forward=1 net.ipv4.conf.all.send_redirects=0
for b in lan:172.16.20.254 dmz:172.16.10.254; do ip -n rt link add ${b%:*} type bridge; ip -n rt addr add ${b#*:}/24 dev ${b%:*}; ip -n rt link set ${b%:*} up; done
a() { ip link add v-$1 netns rt type veth peer name eth0 netns $1; ip -n rt link set v-$1 master $2 up; ip -n $1 addr add $3/24 dev eth0; ip -n $1 link set eth0 up; ip -n $1 route add default via $4; }
a pc lan 172.16.20.30 172.16.20.254; a ns1 lan 172.16.20.53 172.16.20.254
a top dmz 172.16.10.51 172.16.10.254; a auth dmz 172.16.10.53 172.16.10.254; a fake dmz 172.16.10.66 172.16.10.254; ip -n fake addr add 172.16.10.53/32 dev lo
ip netns exec fake sysctl -qw net.ipv4.conf.all.arp_ignore=1
for n in top auth fake; do ./serve.sh $n; done; ./resolver.sh plain
echo "pc .20.30 → ns1 .20.53 → top .10.51 (example.com), auth .10.53 (market.example.com)"

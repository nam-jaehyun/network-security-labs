#!/bin/bash
# 방화벽(fw) 하나로 외부(ext), 서버(dmz), 사무실(lan) 네트워크를 연결한다. VM 밖의 네트워크와는 연결하지 않는다.
# usage: sudo ./net.sh up | down
H="fw outsider web db pc"
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; }
[ "$1" = down ] && { down; echo "지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"
for n in $H; do ip netns add $n; ip -n $n link set lo up; ip netns exec $n sysctl -qw net.ipv6.conf.all.disable_ipv6=1 net.ipv6.conf.default.disable_ipv6=1; done
ip netns exec fw sysctl -qw net.ipv4.ip_forward=1 net.netfilter.nf_conntrack_max=65536 2>/dev/null
ip -n fw link add dmz type bridge; ip -n fw link set dmz up; ip -n fw addr add 172.16.10.254/24 dev dmz
a() { ip link add $1 netns fw type veth peer name eth0 netns $2; ip -n fw link set $1 up; [ -n "$4" ] && ip -n fw addr add $4/24 dev $1 || ip -n fw link set $1 master dmz; ip -n $2 addr add $3/24 dev eth0; ip -n $2 link set eth0 up; ip -n $2 route add default via ${4:-172.16.10.254}; }
a ext outsider 203.0.113.50 203.0.113.254; ip -n outsider addr add 203.0.113.80/24 dev eth0; a p-web web 172.16.10.10; a p-db db 172.16.10.30; a lan pc 172.16.20.30 172.16.20.254
for x in "web 80" "web 443" "web 22" "db 5432" "db 22" "pc 22" "outsider 443 203.0.113.80" "fw 22"; do ip netns exec ${x%% *} setsid python3 port.py ${x#* } >/dev/null 2>&1 & done
sleep 1; echo "ext outsider .50, ext-web .80 | dmz web .10, db .30 | lan pc .30 | fw는 모두 .254"

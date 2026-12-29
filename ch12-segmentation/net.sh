#!/bin/bash
# 하늘마켓의 구역 여섯 개를 방화벽(fw) 하나로 잇는다. VM 밖으로는 이어지지 않는다.
# usage: sudo ./net.sh up | down
Z="ext:203.0.113:50:443 dmz:172.16.10:10:443,22 app:172.16.11:10:8080,22 db:172.16.12:10:5432,22 office:172.16.20:30:445,3389 admin:172.16.99:5:22"
down() { for z in $Z; do n=${z%%:*}; ip netns pids $n 2>/dev/null | xargs -r kill; ip netns del $n 2>/dev/null; done; ip netns del fw 2>/dev/null; }
[ "$1" = down ] && { down; echo "실습 네트워크를 지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"; ip netns add fw; ip -n fw link set lo up; ip netns exec fw sysctl -qw net.ipv4.ip_forward=1
for z in $Z; do IFS=: read n net h ports <<< "$z"; ip netns add $n; ip netns exec $n sysctl -qw net.ipv6.conf.all.disable_ipv6=1; ip link add $n netns fw type veth peer name eth0 netns $n
  ip -n fw addr add $net.254/24 dev $n; ip -n fw link set $n up; ip -n $n link set lo up; ip -n $n addr add $net.$h/24 dev eth0; ip -n $n link set eth0 up; ip -n $n route add default via $net.254
  for p in ${ports//,/ }; do ip netns exec $n setsid python3 port.py $p >/dev/null 2>&1 & done; done
sleep 1; echo "ext .113.50 | dmz .10.10 | app .11.10 | db .12.10 | office .20.30 | admin .99.5"

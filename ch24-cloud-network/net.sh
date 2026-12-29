#!/bin/bash
# 클라우드의 VPC를 흉내 낸다: 인터넷(inet), VPC 라우터(vpc), 서버 셋(web, app, db). VM 밖으로는 이어지지 않는다.
# usage: sudo ./net.sh up | down
H="inet vpc web app db"; P=/run/ns24
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill -9 2>/dev/null; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; rm -rf /run/ns24; }
[ "$1" = down ] && { down; echo "지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"; mkdir -p $P; for n in $H; do ip netns add $n; ip -n $n link set lo up; done; ip netns exec vpc sysctl -qw net.ipv4.ip_forward=1
w() { ip link add eth0 netns $1 type veth peer name $3 netns vpc; ip -n $1 addr add $2/24 dev eth0; ip -n vpc addr add $4/24 dev $3; ip -n $1 link set eth0 up; ip -n vpc link set $3 up; ip -n $1 route add default via $4; }
w inet 203.0.113.50 igw 203.0.113.1; w web 10.20.1.10 public 10.20.1.1; w app 10.20.2.10 private 10.20.2.1; w db 10.20.3.10 data 10.20.3.1
ip -n vpc addr add 169.254.169.254/32 dev lo; ip netns exec vpc nft 'add table ip nat; add chain ip nat post { type nat hook postrouting priority 100; }; add rule ip nat post oifname igw ip saddr 10.20.2.0/24 snat to 203.0.113.1'
for x in inet:80 web:443,22 app:8080,22 db:5432,22; do ip netns exec ${x%%:*} setsid python3 svc.py ${x%%:*} ${x#*:} >/dev/null 2>&1 & done; ip netns exec vpc setsid python3 meta.py >/dev/null 2>&1 & sleep 0.7
for n in web app db; do for g in 1:ACCEPT 2:REJECT; do ip netns exec $n sh -c "exec setsid tcpdump -lnni nflog:${g%%:*} 2>/dev/null | sed -u 's/^/$n ${g#*:} /' >> $P/flow.txt" & done; done; sleep 0.5
echo "inet 203.0.113.50 → vpc 10.20.0.0/16: web 10.20.1.10 (public), app 10.20.2.10 (private), db 10.20.3.10 (data)"

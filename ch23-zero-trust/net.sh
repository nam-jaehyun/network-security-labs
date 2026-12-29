#!/bin/bash
# 회사 노트북(laptop), 개인 노트북(byod), 게이트웨이(gate), 내부 서비스(svc)를 연결한다. VM 외부와는 연결되지 않는다.
# usage: sudo ./net.sh up | down
H="laptop byod gate svc"; P=/run/ns23
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill -9 2>/dev/null; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; rm -rf /etc/netns/$n; done; rm -rf /run/ns23; }
[ "$1" = down ] && { down; echo "지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"; mkdir -p $P; for n in $H; do ip netns add $n; ip -n $n link set lo up; done; ip netns exec gate sysctl -qw net.ipv4.ip_forward=1
w() { ip link add eth0 netns $1 type veth peer name $3 netns gate; ip -n $1 addr add $2/24 dev eth0; ip -n gate addr add $4/24 dev $3; ip -n $1 link set eth0 up; ip -n gate link set $3 up; ip -n $1 route add default via $4; }
w laptop 10.8.0.2 d1 10.8.0.1; w byod 10.8.1.2 d2 10.8.1.1; w svc 172.16.11.10 in1 172.16.11.1
for n in laptop byod; do mkdir -p /etc/netns/$n; echo "$([ $n = laptop ] && echo 10.8.0.1 || echo 10.8.1.1) go.market.example.com" > /etc/netns/$n/hosts; done
cd $P; openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout ca.key -out ca.crt -days 30 -subj "/CN=Market Device CA" 2>/dev/null
for n in gate:go.market.example.com laptop:laptop-kim; do openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout ${n%%:*}.key -out x.csr -subj "/CN=${n#*:}" 2>/dev/null; openssl x509 -req -in x.csr -CA ca.crt -CAkey ca.key -days 30 -out ${n%%:*}.crt -extfile <(echo "subjectAltName=DNS:${n#*:}") 2>/dev/null; done
cd - >/dev/null; cp gate.conf policy.json $P/; echo '{"laptop-kim": {"patch_late": 0, "disk": true}}' > $P/posture.json
ip netns exec svc setsid python3 svc.py >/dev/null 2>&1 & ip netns exec gate setsid python3 pdp.py >/dev/null 2>&1 & sleep 0.6; ip netns exec gate nginx -c $P/gate.conf; echo "laptop 10.8.0.2, byod 10.8.1.2 → gate → svc 172.16.11.10 (게시판 8001, 주문 8002, 인사 8003, 관리 8004, DB 5432)"

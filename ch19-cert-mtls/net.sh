#!/bin/bash
# 앱 서버(app), 주문 API(api), 침입한 기기(intruder)를 한 구역에 두고, 실습용 인증 기관을 만든다. VM 밖으로는 이어지지 않는다.
# usage: sudo ./net.sh up | down
H="hub app api intruder"; P=/run/ns19
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill -9 2>/dev/null; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; rm -rf /etc/netns/$n; done; rm -rf $P; }
[ "$1" = down ] && { down; echo "지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"; mkdir -p $P; for n in $H; do ip netns add $n; ip -n $n link set lo up; mkdir -p /etc/netns/$n; echo "172.16.11.20 api.market.example.com" > /etc/netns/$n/hosts; done
ip -n hub link add br0 type bridge; ip -n hub link set br0 up
i=0; for x in app:172.16.11.10 api:172.16.11.20 intruder:172.16.11.66; do n=${x%%:*}; ip link add p$i netns hub type veth peer name eth0 netns $n; ip -n hub link set p$i master br0 up; ip -n $n addr add ${x#*:}/24 dev eth0; ip -n $n link set eth0 up; i=$((i+1)); done
cp api.conf $P/; echo "app 172.16.11.10 → api 172.16.11.20 (443), intruder 172.16.11.66"

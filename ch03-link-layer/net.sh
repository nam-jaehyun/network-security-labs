#!/bin/bash
# 하늘마켓 사무실의 스위치 한 대를 네트워크 네임스페이스로 만든다. VM 외부와는 연결되지 않는다.
# usage: sudo ./net.sh up | down
H="rt pc printer guest"
down() { pkill -F /run/ns3-rt.pid 2>/dev/null; pkill -F /run/ns3-guest.pid 2>/dev/null; for n in sw $H; do ip netns del $n 2>/dev/null; done; rm -f /run/ns3-*; }
[ "$1" = down ] && { down; echo "실습 네트워크를 삭제했다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down
ip netns add sw; ip -n sw link add br0 type bridge vlan_filtering 0; ip -n sw link set br0 up
i=1
for n in $H; do                                              # 기기마다 스위치 포트 하나: p1 라우터, p2 직원 PC, p3 프린터, p4 회의실
  ip netns add $n; ip link add p$i netns sw type veth peer name eth0 netns $n
  ip -n $n link set eth0 address 02:00:00:00:20:0$i; ip -n $n link set lo up; ip -n $n link set eth0 up
  ip -n sw link set p$i master br0 up; i=$((i+1))
done
ip -n rt addr add 172.16.20.254/24 dev eth0; ip -n pc addr add 172.16.20.30/24 dev eth0
ip -n printer addr add 172.16.20.40/24 dev eth0; ip -n guest addr add 172.16.20.66/24 dev eth0
for n in pc printer guest; do ip -n $n route add default via 172.16.20.254; done
echo "p1=rt(.254) p2=pc(.30) p3=printer(.40) p4=guest(.66)"

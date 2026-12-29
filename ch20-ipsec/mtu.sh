#!/bin/bash
# MTU 문제를 만들고 해결한다. usage: sudo ./mtu.sh block | clamp | off
#   block 패킷이 크다고 알리는 ICMP를 게이트웨이가 보내지 못하게 한다 / clamp TCP 연결 요청에 적힌 MSS를 1360으로 줄인다(MSS Clamping) / off 둘 다 없앤다
for n in gw1 gw2; do case $1 in
block) ip netns exec $n nft 'add table ip m; add chain ip m out { type filter hook output priority 0; }; add rule ip m out icmp type destination-unreachable drop';;
clamp) ip netns exec $n nft 'add table ip c; add chain ip c fwd1 { type filter hook forward priority 0; }; add rule ip c fwd1 tcp flags syn tcp option maxseg size set 1360';;
off) ip netns exec $n nft delete table ip m 2>/dev/null; ip netns exec $n nft delete table ip c 2>/dev/null;; esac; done
for n in office store; do ip -n $n route flush cache; done; echo "mtu: $1"

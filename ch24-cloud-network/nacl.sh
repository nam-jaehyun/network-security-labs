#!/bin/bash
# web이 있는 서브넷에 NACL을 건다(상태를 기억하지 않는다). usage: sudo ./nacl.sh wrong | right | off
#   wrong 들어오는 443번과 나가는 443번만 / right 나가는 쪽에 1024~65535번을 더한다
g() { ip netns exec vpc nft "$@"; }; g delete table ip nacl 2>/dev/null; [ "$1" = off ] && { echo "NACL: 없음"; exit; }
[ "$1" = right ] && p='{ 443, 1024-65535 }' || p=443
g "add table ip nacl; add chain ip nacl sub { type filter hook forward priority -10; }; add rule ip nacl sub iifname igw oifname public tcp dport != 443 drop; add rule ip nacl sub iifname public oifname igw tcp dport != $p drop"; echo "NACL: $1"

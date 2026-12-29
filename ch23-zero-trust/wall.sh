#!/bin/bash
# 게이트웨이의 방화벽. usage: sudo ./wall.sh vpn | gate
#   vpn: VPN처럼 내부 서비스 구역 전체를 연다 / gate: 내부로 가는 전달을 막아 게이트웨이의 443번만 쓰게 한다
[ "$1" = vpn ] || [ "$1" = gate ] || { echo "usage: sudo $0 vpn|gate"; exit 1; }
g() { ip netns exec gate nft "$@"; }; g delete table inet z 2>/dev/null; g 'add table inet z; add chain inet z transit { type filter hook forward priority 0; policy drop; }; add rule inet z transit ct state established,related accept'
[ "$1" = vpn ] && g add rule inet z transit ip saddr { 10.8.0.0/24, 10.8.1.0/24 } ip daddr 172.16.11.0/24 accept; echo "방화벽: $1"

#!/bin/bash
# 사무실(pc), 프록시(proxy), 외부(ext: 뉴스·은행·게임 사이트), 하늘마켓 웹(waf, app)을 방화벽(fw)으로 잇는다. VM 밖으로는 이어지지 않는다.
# usage: sudo ./net.sh up | down
H="fw pc proxy ext waf app"
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill -9 2>/dev/null; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; rm -rf /run/ns13 /etc/netns/pc /etc/netns/proxy; }
[ "$1" = down ] && { down; echo "실습 네트워크를 지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"; mkdir -p /run/ns13; ip netns add fw; ip -n fw link set lo up; ip netns exec fw sysctl -qw net.ipv4.ip_forward=1
a() { ip netns add $1; ip netns exec $1 sysctl -qw net.ipv6.conf.all.disable_ipv6=1; ip link add $1 netns fw type veth peer name eth0 netns $1; ip -n fw addr add ${2%.*}.254/24 dev $1; ip -n fw link set $1 up
      ip -n $1 link set lo up; ip -n $1 addr add $2/24 dev eth0; ip -n $1 link set eth0 up; ip -n $1 route add default via ${2%.*}.254; }
a pc 172.16.20.30; a proxy 172.16.13.8; a ext 203.0.113.80; a waf 172.16.10.10; a app 172.16.11.10
for n in pc proxy; do mkdir -p /etc/netns/$n; printf '127.0.0.1 localhost\n203.0.113.80 news.example.org bank.example.org game.example.org\n172.16.10.10 www.market.example.com\n172.16.13.8 proxy.market.example.com\n' > /etc/netns/$n/hosts; done
./certs.sh; ip netns exec ext setsid python3 site.py /run/ns13/ext.pem >/dev/null 2>&1 & ip netns exec app setsid python3 shop.py >/dev/null 2>&1 &
ip netns exec fw nft -f firewall.nft; ./proxy.sh tunnel; ./waf.sh; echo "pc → proxy 172.16.13.8:3128 → ext (news, bank, game) | 고객 → waf 172.16.10.10 → app"

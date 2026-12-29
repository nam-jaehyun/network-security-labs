#!/bin/bash
# 본사 PC(office)와 매장 PC(store)를 두 VPN 게이트웨이(gw1, gw2)와 인터넷 역할의 라우터(inet)로 연결한다. VM 밖으로는 연결되지 않는다.
# usage: sudo ./net.sh up | nat | down      nat: inet에 NAT를 켜서, 매장 게이트웨이가 공유기 뒤에 있는 환경을 만든다
H="office gw1 inet gw2 store"; P=/var/tmp/ns20
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill -9 2>/dev/null; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; rm -rf $P; }
[ "$1" = down ] && { down; echo "지웠다"; exit; }
[ "$1" = nat ] && { ip netns exec inet nft 'add table ip nat; add chain ip nat post { type nat hook postrouting priority 100; }; add rule ip nat post ip saddr 198.51.100.10 masquerade random'; echo "inet에서 NAT를 켰다: 매장 게이트웨이의 출발지 주소가 203.0.113.1로 바뀐다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|nat|down"; exit 1; }
down; mkdir -m 700 -p $P; for n in $H; do ip netns add $n; ip -n $n link set lo up; ip netns exec $n sysctl -qw net.ipv6.conf.all.disable_ipv6=1 net.ipv6.conf.default.disable_ipv6=1; done
for n in gw1 inet gw2; do ip netns exec $n sysctl -qw net.ipv4.ip_forward=1; done
w() { ip link add $2 netns $1 type veth peer name $5 netns $4; ip -n $1 addr add $3 dev $2; ip -n $4 addr add $6 dev $5; ip -n $1 link set $2 up; ip -n $4 link set $5 up; for a in "$1 $2" "$4 $5"; do set -- $a; ip netns exec $1 ethtool -K $2 tx off tso off gso off gro off >/dev/null 2>&1; done; }
w office eth0 172.16.20.21/24 gw1 lan 172.16.20.1/24; w gw1 wan 203.0.113.10/24 inet wan1 203.0.113.1/24; w gw2 wan 198.51.100.10/24 inet wan2 198.51.100.1/24; w store eth0 172.16.30.21/24 gw2 lan 172.16.30.1/24
ip -n office route add default via 172.16.20.1; ip -n store route add default via 172.16.30.1; ip -n gw1 route add default via 203.0.113.1; ip -n gw2 route add default via 198.51.100.1
ip netns exec store setsid python3 -c "
import http.server
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s): b='매장 재고: 봄 이불 3장\n'.encode()*(1 if s.path=='/' else 400); s.send_response(200); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b)
    def log_message(s,*a): pass
http.server.ThreadingHTTPServer(('',80),H).serve_forever()" >/dev/null 2>&1 &
sleep 0.5; echo "office 172.16.20.21 → gw1 203.0.113.10 → inet → gw2 198.51.100.10 → store 172.16.30.21"

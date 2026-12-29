#!/bin/bash
# 집에서 일하는 노트북(laptop), 인터넷 역할(inet), 회사 게이트웨이(gw), 내부 서버(app, db)를 잇는다. VM 밖으로는 이어지지 않는다.
# usage: sudo ./net.sh up | move | down     move: 노트북이 다른 와이파이로 옮긴다(주소가 바뀐다)
H="laptop inet gw app db"; P=/opt/ns21
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill -9 2>/dev/null; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; rm -rf /opt/ns21; }
[ "$1" = down ] && { down; echo "실습 네트워크를 지웠다"; exit; }
[ "$1" = move ] && { ip -n laptop addr flush dev eth0; ip -n laptop addr add 192.0.2.77/24 dev eth0; ip -n laptop route replace default via 192.0.2.1; echo "laptop의 주소가 192.0.2.77로 바뀌었다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|move|down"; exit 1; }
down; mkdir -p $P; for n in $H; do ip netns add $n; ip -n $n link set lo up; ip netns exec $n sysctl -qw net.ipv6.conf.all.disable_ipv6=1 net.ipv6.conf.default.disable_ipv6=1; done; for n in inet gw; do ip netns exec $n sysctl -qw net.ipv4.ip_forward=1; done
w() { ip link add $2 netns $1 type veth peer name $5 netns $4; ip -n $1 addr add $3 dev $2; ip -n $4 addr add $6 dev $5; ip -n $1 link set $2 up; ip -n $4 link set $5 up; }
w laptop eth0 198.51.100.20/24 inet home 198.51.100.1/24; ip -n inet addr add 192.0.2.1/24 dev home; w gw eth0 203.0.113.10/24 inet office 203.0.113.1/24; w app eth0 172.16.11.10/24 gw lan1 172.16.11.1/24; w db eth0 172.16.12.10/24 gw lan2 172.16.12.1/24
ip -n laptop route add default via 198.51.100.1; ip -n gw route add default via 203.0.113.1; ip -n app route add default via 172.16.11.1; ip -n db route add default via 172.16.12.1
ip netns exec app setsid python3 -c "
import http.server
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s): b=f'사내 게시판: {s.client_address[0]} 님 안녕하세요\n'.encode(); s.send_response(200); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b)
    def log_message(s,*a): pass
http.server.ThreadingHTTPServer(('',80),H).serve_forever()" >/dev/null 2>&1 &
sleep 0.5; echo "laptop 198.51.100.20 → inet → gw 203.0.113.10 → app 172.16.11.10, db 172.16.12.10"

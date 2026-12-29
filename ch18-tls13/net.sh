#!/bin/bash
# 클라이언트(client)와 웹 서버(web)를 연결한다. 편도 25ms, 왕복 50ms의 지연을 넣는다. VM 외부와는 연결되지 않는다.
# usage: sudo ./net.sh up | down
H="client web"; down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill -9 2>/dev/null; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; rm -rf /run/ns18 /etc/netns/client; }
[ "$1" = down ] && { down; echo "지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"; mkdir -p /run/ns18 /etc/netns/client; echo "172.16.10.10 www.market.example.com" > /etc/netns/client/hosts
for n in $H; do ip netns add $n; ip -n $n link set lo up; done
ip link add eth0 netns client type veth peer name eth0 netns web; ip -n client addr add 172.16.10.50/24 dev eth0; ip -n web addr add 172.16.10.10/24 dev eth0
for n in $H; do ip -n $n link set eth0 up; ip netns exec $n ethtool -K eth0 tx off tso off gso off gro off >/dev/null 2>&1; ip netns exec $n tc qdisc add dev eth0 root netem delay 25ms; done
# 실습용 인증 기관과 서버 인증서
cd /run/ns18; openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout ca.key -out ca.crt -days 30 -subj "/CN=Practice CA" 2>/dev/null
openssl req -newkey rsa:2048 -nodes -keyout web.key -out web.csr -subj "/CN=www.market.example.com" 2>/dev/null; openssl x509 -req -in web.csr -CA ca.crt -CAkey ca.key -days 30 -out web.crt -extfile <(echo "subjectAltName=DNS:www.market.example.com") 2>/dev/null; chmod 644 ca.crt
cd - >/dev/null; ip netns exec web nginx -c "$PWD/nginx.conf" || { echo "nginx를 켜지 못했다. 설치와 /run/ns18/error.log를 확인한다"; exit 1; }
echo "client 172.16.10.50 → web 172.16.10.10 (443 새 설정, 8443 이전 설정), 왕복 50ms"

#!/bin/bash
# DNS 서버를 시작한다. 숫자를 주면 UDP 응답의 최대 크기(바이트)를 정한다. usage: ./dns.sh [512]
sudo sh -c '[ -f /run/ns5-dns.pid ] && pkill -F /run/ns5-dns.pid; sleep 0.3'
r() { printf "$1%.0s" $(seq 240); }
sudo ip netns exec web dnsmasq --conf-file=/dev/null --no-resolv --no-hosts --listen-address=172.16.10.10 --bind-interfaces --pid-file=/run/ns5-dns.pid ${1:+--edns-packet-max=$1} \
  --address=/www.market.example.com/172.16.10.10 --txt-record=info.market.example.com,$(r a),$(r b),$(r c),$(r d) && echo "DNS 서버를 시작했다${1:+ (UDP 응답은 $1바이트까지)}"

#!/bin/bash
# 하늘마켓의 서버 네트워크(172.16.10.0/24)와, 점검용 PC(audit)를 만든다. VM 외부와는 연결되지 않는다.
# usage: sudo ./net.sh up | down
H="sw audit web mail db oldnas"
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; rm -rf /run/ns8; }
[ "$1" = down ] && { down; echo "실습 네트워크를 지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; cd "$(dirname "$0")"; mkdir -p /run/ns8; ip netns add sw; ip -n sw link add br0 type bridge; ip -n sw link set br0 up
a() { ip netns add $1; ip netns exec $1 sysctl -qw net.ipv6.conf.all.disable_ipv6=1; ip link add p-$1 netns sw type veth peer name eth0 netns $1; ip -n sw link set p-$1 master br0 up
      ip -n $1 link set lo up; ip -n $1 link set eth0 up; ip -n $1 addr add $2/24 dev eth0; }
a audit 172.16.10.200; a web 172.16.10.10; a mail 172.16.10.25; a db 172.16.10.30; a oldnas 172.16.10.77
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 20 -subj /CN=www.market.example.com -addext subjectAltName=DNS:www.market.example.com,DNS:market.example.com -keyout /run/ns8/key -out /run/ns8/crt 2>/dev/null
s() { ip netns exec $1 setsid python3 service.py $2 $3 >/dev/null 2>&1 & }
s web 80 http:nginx/1.24.0; s web 443 https:nginx/1.24.0; s web 22 ssh:OpenSSH_9.6p1; s web 8080 http:Jetty/9.4.18
s mail 25 smtp:Postfix; s mail 22 ssh:OpenSSH_9.6p1; s db 5432 quiet:PostgreSQL; s db 22 ssh:OpenSSH_9.6p1
s oldnas 21 ftp:vsFTPd-2.3.4; s oldnas 80 http:lighttpd/1.4.28; s oldnas 23 telnet:NAS
sleep 1.5; echo "점검용 PC audit(172.16.10.200)와 서버 네트워크 172.16.10.0/24를 만들었다"

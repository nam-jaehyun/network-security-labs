#!/bin/bash
# 라우터 하나에 외부망(ext), 서버망(dmz), 사무실망(lan)을 연결한다. 사무실에는 스위치 sw가 있다. VM 밖과는 이어져 있지 않다.
# usage: sudo ./net.sh up | down
H="rt web outsider pc insider"
down() { for p in rt insider; do pkill -F /run/ns4-ra-$p.pid 2>/dev/null; done; for n in sw $H; do ip netns del $n 2>/dev/null; done; rm -f /run/ns4-* /tmp/ns4-*.conf; }
[ "$1" = down ] && { down; echo "지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down
for n in sw $H; do ip netns add $n; ip -n $n link set lo up; done
ip netns exec sw sysctl -qw net.ipv6.conf.default.disable_ipv6=1
ip -n sw link add br0 type bridge; ip -n sw link set br0 up
link() { ip link add $2 netns $1 type veth peer name $4 netns $3; ip -n $1 link set $2 up; ip -n $3 link set $4 up; }   # 기기 인터페이스 기기 인터페이스
ip netns exec rt sysctl -qw net.ipv4.ip_forward=1 net.ipv6.conf.all.forwarding=1 net.ipv4.conf.all.rp_filter=0 net.ipv4.conf.default.rp_filter=0
link rt ext outsider eth0; link rt dmz web eth0; link rt lan sw p1; link pc eth0 sw p2; link insider eth0 sw p3
ip -n rt link set lan address 02:00:00:00:20:01; ip -n pc link set eth0 address 02:00:00:00:20:02; ip -n insider link set eth0 address 02:00:00:00:20:03
for n in rt:lan pc:eth0 insider:eth0; do ip -n ${n%:*} link set ${n#*:} down; ip -n ${n%:*} link set ${n#*:} up; done   # IPv6 주소를 새 MAC으로
for p in p1 p2 p3; do ip -n sw link set $p master br0; done
ip -n rt addr add 203.0.113.254/24 dev ext; ip -n rt addr add 172.16.10.254/24 dev dmz; ip -n rt addr add 172.16.20.254/24 dev lan
ip -n rt -6 addr add 2001:db8:20::1/64 dev lan nodad
a() { ip -n $1 addr add $2/24 dev eth0; ip -n $1 route add default via $3; }
a outsider 203.0.113.50 203.0.113.254; a web 172.16.10.10 172.16.10.254; a pc 172.16.20.30 172.16.20.254; a insider 172.16.20.66 172.16.20.254
echo "rt(.254)  ext: outsider 203.0.113.50  dmz: web 172.16.10.10  lan: pc 172.16.20.30, insider 172.16.20.66"

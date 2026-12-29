#!/bin/bash
# 라우터 네 대로 만든 작은 인터넷. isp(65001) 가운데, market(65010)·user(65020)·other(65066)가 연결된다. VM 외부와는 연결되지 않는다.
# usage: sudo ./net.sh up | down
R="isp market user other"
down() { pkill -F /run/ns6-rtr.pid 2>/dev/null; for n in $R; do ip netns pids $n 2>/dev/null | xargs -r kill; done; sleep 0.5; for n in $R; do ip netns del $n 2>/dev/null; rm -rf /etc/frr/$n /var/run/frr/$n; done; rm -f /run/ns6-*; }
[ "$1" = down ] && { down; echo "실습 네트워크를 지웠다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; here=$(cd "$(dirname "$0")" && pwd)
for n in $R; do ip netns add $n; ip -n $n link set lo up; ip netns exec $n sysctl -qw net.ipv4.ip_forward=1 net.ipv6.conf.all.disable_ipv6=1; done
i=1
for n in market user other; do ip link add to-$n netns isp type veth peer name to-isp netns $n; ip -n isp addr add 10.0.$i.1/30 dev to-$n; ip -n isp link set to-$n up; ip -n $n addr add 10.0.$i.2/30 dev to-isp; ip -n $n link set to-isp up; i=$((i+1)); done
ip -n market addr add 198.51.100.10/24 dev lo; ip -n user addr add 192.0.2.10/24 dev lo; ip -n other addr add 203.0.113.10/24 dev lo; ip -n other addr add 198.51.100.10/32 dev lo
for n in market other; do ip netns exec $n setsid python3 $here/who.py $n >/dev/null 2>&1 & done
ip netns exec isp setsid python3 $here/rtr.py >/dev/null 2>&1 &
for n in $R; do mkdir -p /etc/frr/$n /var/run/frr/$n; cp $here/conf/$n.conf /etc/frr/$n/frr.conf; echo "service integrated-vtysh-config" > /etc/frr/$n/vtysh.conf; chown -R frr:frr /etc/frr/$n /var/run/frr/$n
  ip netns exec $n /usr/lib/frr/zebra -d -N $n -i /var/run/frr/$n/zebra.pid >/dev/null 2>&1; m=; [ $n = isp ] && m="-M rpki"; ip netns exec $n /usr/lib/frr/bgpd -d -N $n -i /var/run/frr/$n/bgpd.pid $m >/dev/null 2>&1; vtysh -N $n -b >/dev/null 2>&1; done
sleep 8; echo "isp(65001) ── market(65010) 198.51.100.0/24, user(65020) 192.0.2.0/24, other(65066) 203.0.113.0/24"

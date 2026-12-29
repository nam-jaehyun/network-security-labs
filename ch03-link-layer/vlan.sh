#!/bin/bash
# 포트마다 VLAN을 지정한다. p1은 트렁크, p2·p3은 VLAN 10, p4는 VLAN 20. usage: sudo ./vlan.sh
s() { ip netns exec sw "$@"; }
s ip link set br0 type bridge vlan_filtering 1
for p in p2 p3; do s bridge vlan del dev $p vid 1; s bridge vlan add dev $p vid 10 pvid untagged; done
s bridge vlan del dev p4 vid 1; s bridge vlan add dev p4 vid 20 pvid untagged
s bridge vlan del dev p1 vid 1; s bridge vlan add dev p1 vid 10; s bridge vlan add dev p1 vid 20
ip -n rt addr flush dev eth0
for v in 10 20; do ip -n rt link add link eth0 name eth0.$v type vlan id $v; ip -n rt link set eth0.$v up; done
ip -n rt addr add 172.16.20.254/24 dev eth0.10; ip -n rt addr add 172.16.30.254/24 dev eth0.20
ip netns exec rt sysctl -qw net.ipv4.ip_forward=0
ip -n guest addr flush dev eth0; ip -n guest addr add 172.16.30.66/24 dev eth0; ip -n guest route replace default via 172.16.30.254
s nft add element bridge guard arp_ok '{ "p1" . 02:00:00:00:20:01 . 172.16.30.254, "p4" . 02:00:00:00:20:04 . 172.16.30.66 }' 2>/dev/null   # ARP 검사에서 허용할 짝도 새 주소로 추가한다

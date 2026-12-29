#!/bin/bash
# WireGuard를 두 곳에 만든다. usage: sudo ./wg.sh setup | steal <주소> | remove | show
#   steal: 노트북이 Allowed IPs에 없는 출발지 주소를 쓴다 / remove: 게이트웨이에서 노트북의 키를 지운다
P=/opt/ns21; wgn() { ip netns exec $1 wg "${@:2}"; }
case $1 in
setup) umask 077; for n in laptop gw; do wg genkey > $P/$n.key; wg pubkey < $P/$n.key > $P/$n.pub; ip -n $n link del wg0 2>/dev/null; ip -n $n link add wg0 type wireguard; done
wgn gw set wg0 listen-port 51820 private-key $P/gw.key peer $(cat $P/laptop.pub) allowed-ips 10.8.0.2/32
wgn laptop set wg0 private-key $P/laptop.key peer $(cat $P/gw.pub) endpoint 203.0.113.10:51820 allowed-ips 10.8.0.1/32,172.16.0.0/16
ip -n gw addr add 10.8.0.1/24 dev wg0; ip -n laptop addr add 10.8.0.2/24 dev wg0; ip -n gw link set wg0 up; ip -n laptop link set wg0 up; ip -n laptop route add 172.16.0.0/16 dev wg0
ip netns exec gw nft 'add table inet f; add chain inet f transit { type filter hook forward priority 0; policy drop; }; add rule inet f transit ct state established,related accept; add rule inet f transit iifname "wg0" ip saddr 10.8.0.2 ip daddr 172.16.11.10 tcp dport 80 accept'
echo "노트북 10.8.0.2, 게이트웨이 10.8.0.1 (UDP 51820). 사내망은 게시판(app:80)만 허용한다";;
steal) ip -n laptop addr add $2/24 dev wg0; ip netns exec laptop ping -I $2 -c 2 -i 0.3 -W 1 10.8.0.1 | grep packets; ip -n laptop addr del $2/24 dev wg0;;
remove) wgn gw set wg0 peer $(cat $P/laptop.pub) remove; echo "게이트웨이에서 노트북의 공개 키를 지웠다";;
show) wgn gw show wg0;;
esac

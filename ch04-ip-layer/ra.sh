#!/bin/bash
# IPv6 라우터 광고(RA)를 보낸다. rt는 정상 RA, insider는 위조 RA다. usage: ./ra.sh rt|insider
case $1 in
  rt) i=lan; p=2001:db8:20::/64;;
  insider) i=eth0; p=2001:db8:66::/64;;
  *) echo "usage: $0 rt|insider"; exit 1;;
esac
printf 'interface %s { AdvSendAdvert on; MinRtrAdvInterval 3; MaxRtrAdvInterval 4; prefix %s { }; };\n' $i $p > /tmp/ns4-$1.conf
[ $1 = insider ] && ./on.sh insider sysctl -qw net.ipv6.conf.all.forwarding=1
sudo ip netns exec $1 radvd -C /tmp/ns4-$1.conf -p /run/ns4-ra-$1.pid -m none || exit 1
echo "$1: RA 전송 시작 (프리픽스 $p)"; sleep 6

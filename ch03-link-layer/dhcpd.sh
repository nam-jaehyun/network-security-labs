#!/bin/bash
# DHCP 서버를 켠다. rt는 정상 서버, guest는 가짜 서버다. usage: ./dhcpd.sh rt|guest
case $1 in
  rt)    a=172.16.20.100,172.16.20.109; gw=172.16.20.254;;
  guest) a=172.16.20.200,172.16.20.209; gw=172.16.20.66;;
  *) echo "usage: $0 rt|guest"; exit 1;;
esac
sudo ip netns exec $1 dnsmasq --conf-file=/dev/null --port=0 --interface=eth0 --bind-interfaces --no-ping --dhcp-authoritative \
  --dhcp-range=$a,1h --dhcp-option=3,$gw --pid-file=/run/ns3-$1.pid --dhcp-leasefile=/run/ns3-$1.lease && echo "$1: DHCP 서버 시작, 기본 게이트웨이 $gw"

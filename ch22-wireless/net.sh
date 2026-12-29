#!/bin/bash
# 가상 무선 장치 셋으로 AP(ap), 노트북(sta), 비인가 AP(rogue)를 만들고, RADIUS 서버(radius)를 AP와 유선으로 연결한다.
# 전파는 나가지 않는다. 커널 모듈(mac80211_hwsim)이 무선 구간을 가상으로 만든다. usage: sudo ./net.sh up | down
H="ap sta rogue radius"; P=/run/ns22
down() { for n in $H; do ip netns pids $n 2>/dev/null | xargs -r kill -9 2>/dev/null; done; sleep 0.3; for n in $H; do ip netns del $n 2>/dev/null; done; sleep 0.5; modprobe -r mac80211_hwsim 2>/dev/null; rm -rf /run/ns22; }
[ "$1" = down ] && { down; echo "실습 네트워크를 제거했다"; exit; }
[ "$1" = up ] || { echo "usage: sudo $0 up|down"; exit 1; }
down; mkdir -p $P; cd $P; modprobe mac80211_hwsim radios=3 || exit 1; sleep 1; for n in $H; do ip netns add $n; ip -n $n link set lo up; done
set -- ap sta rogue; for d in /sys/class/mac80211_hwsim/hwsim[0-2]; do phy=$(ls $d/ieee80211); w=$(ls $d/net); iw phy $phy set netns name $1; ip -n $1 link set $w name wlan0; shift; done
ip link add eth0 netns ap type veth peer name eth0 netns radius; ip -n ap addr add 172.16.99.2/24 dev eth0; ip -n radius addr add 172.16.99.40/24 dev eth0; ip -n ap link set eth0 up; ip -n radius link set eth0 up
ca() { openssl req -x509 -newkey rsa:2048 -nodes -keyout $1-ca.key -out $1-ca.crt -days 30 -subj "/CN=$2" 2>/dev/null; openssl req -newkey rsa:2048 -nodes -keyout $1.key -out $1.csr -subj "/CN=radius.market.example.com" 2>/dev/null; openssl x509 -req -in $1.csr -CA $1-ca.crt -CAkey $1-ca.key -days 30 -out $1.crt -extfile <(echo "subjectAltName=DNS:radius.market.example.com") 2>/dev/null; }
ca market "Market Internal CA"; ca other "Someone Else CA"
echo "ap $(ip netns exec ap cat /sys/class/net/wlan0/address), rogue $(ip netns exec rogue cat /sys/class/net/wlan0/address), sta $(ip netns exec sta cat /sys/class/net/wlan0/address), radius 172.16.99.40"

#!/bin/bash
# 권한 DNS 서버(nsd)를 켠다. 서명한 존 파일(.signed)이 있으면 그것을 쓴다. usage: sudo ./serve.sh top|auth|fake
cd "$(dirname "$0")"; n=$1; ip=172.16.10.53; case $n in top) ip=172.16.10.51 z=example.com f=example.com;; auth) z=market.example.com f=market.example.com;; fake) z=market.example.com f=fake.market.example.com;; esac
[ -f zones/$f.signed ] && f=$f.signed; d=/run/ns7/$n; [ -f $d/pid ] && kill $(cat $d/pid) && sleep 0.5; mkdir -p $d; cp zones/$f $d/zone
cat > $d/nsd.conf <<C
server:
  pidfile: $d/pid
  zonesdir: $d
  database: ""
  xfrdfile: $d/xfrd
  zonelistfile: $d/list
  username: ""
  ip-address: $ip
remote-control:
  control-enable: no
zone:
  name: $z
  zonefile: zone
C
ip netns exec $n nsd -c $d/nsd.conf 2>/dev/null

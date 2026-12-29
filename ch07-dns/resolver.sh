#!/bin/bash
# 사내 DNS 서버(unbound)를 켠다. usage: sudo ./resolver.sh plain | check | tls
#   plain 검증 없이 / check DNSSEC 검증 / tls 검증 + DoT 질의(853번)도 받음
cd "$(dirname "$0")"; m=$1; case $m in plain|check|tls) ;; *) echo "usage: sudo $0 plain|check|tls"; exit 1;; esac
d=/etc/unbound/ns7; mkdir -p $d; [ -f /run/ns7/ns1.pid ] && kill $(cat /run/ns7/ns1.pid) 2>/dev/null && sleep 0.5
{ cat <<C
server:
  interface: 172.16.20.53
  access-control: 172.16.20.0/24 allow
  username: ""
  chroot: ""
  directory: "$d"
  pidfile: ""
  use-syslog: no
  do-ip6: no
  verbosity: 1
  val-log-level: 2
  include: "$d/block.conf"
C
[ $m = plain ] && echo '  module-config: "iterator"' || { echo '  module-config: "validator iterator"'; echo "  trust-anchor-file: \"$d/anchor\""; cp keys/anchor $d/anchor; }
[ $m = tls ] && { cp keys/ns1.* $d/; printf '  interface: 172.16.20.53@853\n  tls-port: 853\n  tls-service-key: "%s/ns1.key"\n  tls-service-pem: "%s/ns1.crt"\n' $d $d; }
printf 'stub-zone:\n  name: "example.com"\n  stub-addr: 172.16.10.51\n'; } > $d/ns1.conf
cp block.conf $d/block.conf; ip netns exec ns1 setsid unbound -d -c $d/ns1.conf > /run/ns7/ns1.log 2>&1 & 
sleep 1; ip netns pids ns1 | head -1 > /run/ns7/ns1.pid; [ -s /run/ns7/ns1.pid ] && echo "ns1: $m" || { echo "ns1이 켜지지 않았다"; tail -2 /run/ns7/ns1.log; exit 1; }

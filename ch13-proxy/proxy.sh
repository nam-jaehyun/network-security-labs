#!/bin/bash
# 프록시(squid)를 켠다. usage: sudo ./proxy.sh tunnel | block | inspect
#   tunnel 터널만 연결한다 / block 게임 사이트를 도메인으로 차단한다 / inspect TLS를 복호화해 검사한다(은행은 예외)
cd "$(dirname "$0")"; m=$1; d=/run/ns13/squid; ip netns pids proxy 2>/dev/null | xargs -r kill -9 2>/dev/null; sleep 0.5; rm -rf $d; mkdir -p $d; P="http_port 3128"
[ $m = inspect ] && { /usr/lib/squid/security_file_certgen -c -s $d/db -M 4MB >/dev/null; P="http_port 3128 ssl-bump cert=/run/ns13/company.pem generate-host-certificates=on"; }
{ cat <<C
$P
visible_hostname proxy.market.example.com
cache deny all
pid_filename $d/pid
cache_log $d/cache.log
logformat short %{%H:%M:%S}tl %>a %Ss/%03>Hs %rm %ru
access_log stdio:$d/access.log short
strip_query_terms off
acl office src 172.16.20.0/24
acl blocked dstdomain .game.example.org
C
[ $m != tunnel ] && echo 'http_access deny blocked'
[ $m = inspect ] && cat <<C
sslcrtd_program /usr/lib/squid/security_file_certgen -s $d/db -M 4MB
tls_outgoing_options cafile=/run/ns13/world.crt
acl private ssl::server_name .bank.example.org
acl step1 at_step SslBump1
ssl_bump peek step1
ssl_bump splice private
ssl_bump bump all
C
printf 'http_access allow office\nhttp_access deny all\n'; } > $d/squid.conf
chown -R proxy:proxy $d; ip netns exec proxy squid -f $d/squid.conf && sleep 2; echo "proxy: $m"

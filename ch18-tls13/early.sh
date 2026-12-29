#!/bin/bash
# 한 번 접속해 세션 티켓을 받아 두고, 다음 접속에서 Client Hello와 함께 요청을 보낸다(0-RTT). usage: ./on.sh client ./early.sh <경로>
h=www.market.example.com; d=$(mktemp -d); o="openssl s_client -connect $h:443 -servername $h -CAfile /run/ns18/ca.crt -tls1_3 -quiet"
(printf "GET / HTTP/1.1\r\nHost: $h\r\nConnection: close\r\n\r\n"; sleep 0.5) | $o -sess_out $d/s >/dev/null 2>&1
printf "GET $1 HTTP/1.1\r\nHost: $h\r\nConnection: close\r\n\r\n" > $d/req; sleep 0.4 | $o -sess_in $d/s -early_data $d/req 2>/dev/null | tr -d '\r' | sed -n '1p;$p'; rm -rf $d

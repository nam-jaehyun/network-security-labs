#!/bin/bash
# 서버가 허용하는 TLS 버전과 암호 스위트를 하나씩 접속해 확인한다. usage: ./on.sh client ./scan.sh 443
h=www.market.example.com; timeout 3 bash -c "</dev/tcp/$h/$1" 2>/dev/null || { echo "$1번 포트에 연결하지 못했다"; exit 1; }
for v in 1 1_1 1_2 1_3; do o=$(echo | timeout 5 openssl s_client -connect $h:$1 -servername $h -tls$v -cipher 'ALL:@SECLEVEL=0' 2>/dev/null); c=$(echo "$o" | grep -m1 -oE 'Cipher is [^ ]+' | cut -c11-); [ "$c" = "(NONE)" ] && c=""; printf 'TLS %-4s %s\n' "$(echo ${v/_/.} | sed 's/^1$/1.0/')" "${c:-거절}"; done
for c in AES128-SHA ECDHE-RSA-AES128-GCM-SHA256; do echo | timeout 5 openssl s_client -connect $h:$1 -servername $h -tls1_2 -cipher "$c:@SECLEVEL=0" 2>/dev/null | grep -q "Cipher is $c" && r=허용 || r=거절; printf '%-28s %s\n' $c "$r"; done

#!/bin/bash
# 주문 API를 켠다(이미 켜져 있으면 설정만 다시 읽는다). usage: sudo ./api.sh leaf | full | mtls | crl
#   leaf 서버 인증서만 보냄 / full 중간 인증서까지 보냄 / mtls 상대의 인증서도 확인 / crl 폐기 목록까지 확인
P=/run/ns19; c=$P/api.full.pem; [ "$1" = leaf ] && c=$P/api.crt; m=""; who='"주문 API: 응답 (클라이언트 인증 없음)\n"'
if [ "$1" = mtls ] || [ "$1" = crl ]; then m="ssl_client_certificate $P/chain.pem; ssl_verify_client on; ssl_verify_depth 2;"; who='"주문 API: 안녕하세요, $ssl_client_s_dn\n"'; fi
[ "$1" = crl ] && { cat $P/crl.pem <(openssl ca -batch -config <(sed "s#db/index.txt#db/root.txt#" $P/ca.cnf) -cert $P/root.crt -keyfile $P/root.key -gencrl 2>/dev/null) > $P/crls.pem; m="$m ssl_crl $P/crls.pem;"; }
allow='default 0; "CN=app.market.example.com" 1;'; cat > $P/mode.conf <<C
map \$ssl_client_s_dn \$ok { $allow }
server { listen 443 ssl; server_name api.market.example.com; ssl_certificate $c; ssl_certificate_key $P/api.key; ssl_session_tickets off; ssl_session_cache off; $m
location / { return 200 $who; }
location /refund { if (\$ok = 0) { return 403 "환불 권한이 없는 이름이다\n"; } return 200 "환불했다\n"; } }
C
if [ -f $P/nginx.pid ] && kill -0 $(cat $P/nginx.pid) 2>/dev/null; then ip netns exec api nginx -c $P/api.conf -s reload 2>/dev/null; else ip netns exec api nginx -c $P/api.conf 2>/dev/null; fi; sleep 0.5; echo "주문 API: $1"

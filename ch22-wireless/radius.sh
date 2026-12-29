#!/bin/bash
# RADIUS 서버를 켠다(hostapd를 RADIUS 서버로만 쓴다). usage: sudo ./radius.sh start | off <계정>     off: 그 계정을 비활성화한다
P=/run/ns22; cd $P; [ -f secret ] || openssl rand -hex 16 > secret
if [ "$1" = start ]; then printf '"anonymous" PEAP\n"kim" MSCHAPV2 "spring-7421" [2]\nradius_accept_attr=64:d:13\nradius_accept_attr=65:d:6\nradius_accept_attr=81:s:20\n"lee" MSCHAPV2 "autumn-1138" [2]\nradius_accept_attr=64:d:13\nradius_accept_attr=65:d:6\nradius_accept_attr=81:s:30\n' > users
else sed -i "/^\"$2\"/,+3d" users; fi
echo "172.16.99.2 $(cat secret)" > clients; echo "driver=none
eap_server=1
eap_user_file=$P/users
ca_cert=$P/market-ca.crt
server_cert=$P/market.crt
private_key=$P/market.key
radius_server_clients=$P/clients
radius_server_auth_port=1812" > radius.conf
ip netns pids radius | xargs -r kill 2>/dev/null; sleep 0.5; ip netns exec radius hostapd -B radius.conf >/dev/null; sleep 0.5; echo "RADIUS: $*"

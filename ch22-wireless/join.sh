#!/bin/bash
# 노트북을 무선 네트워크에 접속시킨다. usage: sudo ./join.sh psk|sae <비밀번호> | eap <계정> <비밀번호> [nocheck]     nocheck: 서버 인증서를 검증하지 않는다
P=/run/ns22; cd $P; ip netns pids sta | xargs -r kill 2>/dev/null; sleep 0.5; rm -f sta.log; ip -n sta link set wlan0 up
case $1 in psk) n="ssid=\"market-guest\" key_mgmt=WPA-PSK psk=\"$2\"";; sae) n="ssid=\"market-guest\" key_mgmt=SAE sae_password=\"$2\" ieee80211w=2";;
eap) n="ssid=\"market-staff\" key_mgmt=WPA-EAP-SHA256 ieee80211w=2 eap=PEAP identity=\"$2\" anonymous_identity=\"anonymous\" password=\"$3\" phase2=\"auth=MSCHAPV2\""; [ "$4" = nocheck ] || n="$n ca_cert=\"$P/market-ca.crt\" domain_match=\"radius.market.example.com\"";; esac
printf "ctrl_interface=$P/ctrl\nnetwork={\n%s\n}\n" "$(echo "$n" | sed -E 's/ ([a-z0-9_]+=)/\n\1/g')" > sta.conf
ip netns exec sta wpa_supplicant -dt -B -i wlan0 -c sta.conf -f sta.log >/dev/null
for i in $(seq 24); do grep -qE 'CTRL-EVENT-CONNECTED|EAP-FAILURE|WRONG_KEY|auth_failures' sta.log && break; sleep 0.5; done; sleep 0.5
sed -E 's/^[0-9.]+: //' sta.log | grep '^wlan0: ' | grep -E 'EAP-PEER-CERT depth=0|TLS-CERT-ERROR|EAP-MSCHAPV2|EAP-SUCCESS|EAP-FAILURE|CTRL-EVENT-CONNECTED|WRONG_KEY|auth_failures' | sed -E 's/^wlan0: //; s/CTRL-EVENT-//; s/ hash=[0-9a-f]*//; s/ err=.*//; s/ \[id=.*//; s/ id=0.*auth_failures=[0-9]* / /' | awk '!s[$0]++' | cut -c1-140 | head -5

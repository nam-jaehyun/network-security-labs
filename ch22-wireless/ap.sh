#!/bin/bash
# AP를 켠다. usage: sudo ./ap.sh psk <비밀번호> | sae <비밀번호> | eap | rogue | off
#   psk WPA2-Personal / sae WPA3-Personal / eap 802.1X(RADIUS 서버로 인증하고 VLAN을 할당한다) / rogue 비인가 AP가 같은 SSID를 쓴다 / off 등록된 AP를 끈다
P=/run/ns22; cd $P; base() { echo "interface=wlan0
driver=nl80211
ssid=$1
hw_mode=g
channel=$2
wpa=2
rsn_pairwise=CCMP"; }
[ "$1" != rogue ] && ip netns pids ap | xargs -r kill 2>/dev/null; sleep 0.5
case $1 in
off) echo "등록된 AP를 껐다"; exit;;
psk) { base market-guest 1; echo "wpa_key_mgmt=WPA-PSK
wpa_passphrase=$2"; } > ap.conf;;
sae) { base market-guest 1; echo "wpa_key_mgmt=SAE
sae_password=$2
ieee80211w=2"; } > ap.conf;;
eap) echo "* wlan0.#" > vlan; { base market-staff 1; echo "wpa_key_mgmt=WPA-EAP-SHA256
ieee80211w=2
ieee8021x=1
own_ip_addr=172.16.99.2
nas_identifier=ap-1
auth_server_addr=172.16.99.40
auth_server_port=1812
auth_server_shared_secret=$(cat secret)
dynamic_vlan=2
vlan_file=$P/vlan
vlan_tagged_interface=eth0"; } > ap.conf;;
rogue) printf '* PEAP\n"kim" MSCHAPV2 "not-the-real-one" [2]\n' > rogue.users; { base market-staff 6; echo "wpa_key_mgmt=WPA-EAP-SHA256
ieee80211w=2
ieee8021x=1
eap_server=1
eap_user_file=$P/rogue.users
ca_cert=$P/other-ca.crt
server_cert=$P/other.crt
private_key=$P/other.key"; } > rogue.conf; ip netns exec rogue hostapd -B rogue.conf >/dev/null; sleep 1; echo "비인가 AP를 켰다: market-staff, 채널 6"; exit;;
esac
ip netns exec ap hostapd -B -f ap.log ap.conf >/dev/null && sleep 1; echo "AP: $1"

#!/bin/bash
# 노트북의 무선 연결 상태를 본다. usage: sudo ./state.sh
ip netns exec sta wpa_cli -p /run/ns22/ctrl -i wlan0 status | grep -E '^(ssid|bssid|key_mgmt|pmf|pairwise|wpa_state|EAP state|selectedMethod|eap_tls)' | sort

#!/bin/bash
# 방금 접속할 때 주고받은 SAE와 4-way Handshake 메시지를 노트북의 로그에서 골라 보여 준다. usage: sudo ./handshake.sh
grep -E 'SAE: Selected|SAE: (Commit|Confirm)|SME: SAE (commit|authentication transaction)|RX message [13] of 4-Way|Sending EAPOL-Key [24]/4|Key negotiation completed' /run/ns22/sta.log | awk '{t=$1+0; if(!b)b=t; $1=""; printf "%4.0fms%s\n",(t-b)*1000,$0}' | sed -E 's/ wlan0: / /; s/ from ([0-9a-f:]+).*/ (AP에서)/; s/ with [0-9a-f:]+ / /' | head -8

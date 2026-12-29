#!/bin/bash
# PCAP을 Zeek으로 읽어 log/<날>/에 로그를 남긴다. usage: sudo ./zeek.sh day1 day2
cd "$(dirname "$0")"
for d in "$@"; do rm -rf log/$d; mkdir -p log/$d; docker run --rm --network none -v "$PWD:/w" -w /w/log/$d zeek/zeek:8.0 zeek -C -r /w/pcap/$d.pcap; [ -n "$SUDO_UID" ] && chown -R $SUDO_UID log; echo "$d: $(ls log/$d | tr '\n' ' ')"; done

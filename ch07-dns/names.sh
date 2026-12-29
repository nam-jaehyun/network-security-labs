#!/bin/bash
# 사내 DNS 서버에서 PC의 패킷을 캡처해, 패킷 내용에 평문으로 보이는 이름을 센다. usage: ./names.sh <포트> pc <명령…>
p=$1; shift
OPT=-qA ./watch.sh ns1 "host 172.16.20.30 and port $p" "$@" | grep -aoE '[a-z0-9]+\.market\.example\.com' | sort | uniq -c

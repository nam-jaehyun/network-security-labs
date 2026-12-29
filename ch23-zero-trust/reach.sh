#!/bin/bash
# 기기에서 내부 서비스 다섯 개와 게이트웨이의 443번에 접속되는지 본다. usage: ./on.sh laptop ./reach.sh
n=0; for x in 게시판:8001 주문:8002 인사:8003 관리:8004 DB:5432; do timeout 1 bash -c "</dev/tcp/172.16.11.10/${x#*:}" 2>/dev/null && { r=접속됨; n=$((n+1)); } || r="-"; printf '%s %s   ' "${x%%:*}" "$r"; done; echo; timeout 1 bash -c "</dev/tcp/$(ip route | awk '/default/{print $3}')/443" 2>/dev/null && g=접속됨 || g="-"; echo "직접 접속되는 서비스 $n개, 게이트웨이 443번 $g"

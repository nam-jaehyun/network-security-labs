#!/bin/bash
# 주문 API를 호출한다. usage: ./on.sh app ./call.sh [인증서 이름] [경로]
P=/run/ns19; a=(); [ -n "$1" ] && [ "$1" != - ] && a=(--cert $P/$1.full.pem --key $P/$1.key); o=$(curl -sS -m 5 --cacert $P/root.crt "${a[@]}" https://api.market.example.com${2:-/} 2>&1); echo "$o" | grep -oE '주문 API.*|환불.*|curl: .*|<title>.*</title>' | head -1

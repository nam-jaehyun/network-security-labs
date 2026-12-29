#!/bin/bash
# 게이트웨이에 로그인하거나 서비스를 연다. usage: ./on.sh laptop ./go.sh login <이름> <비밀번호> [일회용 비밀번호] | <서비스>
P=/run/ns23; me=$(ip netns identify $$); j=$P/$me.jar; a=(-s -m 5 --cacert $P/ca.crt -b $j -c $j); [ -f $P/$me.crt ] && a+=(--cert $P/$me.crt --key $P/$me.key); u=https://go.market.example.com
if [ "$1" = login ]; then d=(-d "user=$2" --data-urlencode "pw=$3"); [ -n "$4" ] && d+=(-d "otp=$4"); curl "${a[@]}" "${d[@]}" $u/login; else curl "${a[@]}" $u/$1; fi

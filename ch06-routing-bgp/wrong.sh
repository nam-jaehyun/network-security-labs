#!/bin/bash
# other(65066)가 남의 대역을 잘못 광고한다. 이 실습 네트워크 안에서만 쓴다. usage: ./wrong.sh 24 | 25 | off
v() { ./vt.sh other 'conf t' 'router bgp 65066' 'address-family ipv4 unicast' "$@"; }
v 'no network 198.51.100.0/24' >/dev/null 2>&1; v 'no network 198.51.100.0/25' >/dev/null 2>&1
[ "$1" = off ] && echo "광고를 중지했다" || { v "network 198.51.100.0/$1"; echo "other가 198.51.100.0/$1를 광고한다"; }; sleep 2

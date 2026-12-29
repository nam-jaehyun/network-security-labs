#!/bin/bash
# 지정한 라우터의 명령줄(vtysh)에서 명령을 실행한다. usage: ./vt.sh isp 'show ip bgp'
n=$1; shift; a=(); for c in "$@"; do a+=(-c "$c"); done
exec sudo ip netns exec $n vtysh -N $n "${a[@]}"

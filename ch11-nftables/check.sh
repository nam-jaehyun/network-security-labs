#!/bin/bash
# 정해 둔 접속 11가지를 시험하고 기대 결과와 비교한다. usage: ./check.sh
t() { ./on.sh $1 nc -z -w 1 $3 $4 >/dev/null 2>&1 && r=허용 || r=차단; [ $r = $5 ] && m=맞음 || m="다름 ←"; printf "%-9s → %-8s %-5s 기대 %s  실제 %s  %s\n" $1 $2 $4 $5 $r "$m"; }
t outsider web 172.16.10.10 443 허용;  t outsider web 172.16.10.10 22 차단;   t outsider db 172.16.10.30 5432 차단
t outsider pc 172.16.20.30 22 차단;    t outsider fw 203.0.113.254 22 차단;   t pc web 172.16.10.10 443 허용; t pc web 172.16.10.10 22 허용
t pc db 172.16.10.30 5432 차단;        t pc ext-web 203.0.113.80 443 허용;    t pc fw 172.16.20.254 22 허용;  t web pc 172.16.20.30 22 차단

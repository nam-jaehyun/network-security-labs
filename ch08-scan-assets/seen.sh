#!/bin/bash
# web이 받은 SYN을 캡처하며 명령을 실행하고, 출발지별로 접속을 시도한 포트의 수를 센다. usage: ./seen.sh <실행할 호스트> <명령…>
log=$(mktemp); trap 'rm -f "$log"' EXIT
sudo timeout 6 ip netns exec web tcpdump -l -nn -t -i eth0 'tcp[13] == 2' 2>/dev/null > "$log" & sleep 1; ./on.sh "$@" >/dev/null 2>&1; wait
awk '/Flags/ {split($2,a,"."); split($4,b,"."); sub(":","",b[5]); k=a[1]"."a[2]"."a[3]"."a[4]; if(!((k,b[5]) in s)){s[k,b[5]]=1; n[k]++}} END{for(k in n) print k": 포트 "n[k]"개"}' "$log"

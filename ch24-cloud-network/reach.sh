#!/bin/bash
# 어디에서 어디로 접속되는지 표로 보여 준다. usage: sudo ./reach.sh
D="web:443:10.20.1.10 web:22:10.20.1.10 app:8080:10.20.2.10 app:22:10.20.2.10 db:5432:10.20.3.10 db:22:10.20.3.10 인터넷:80:203.0.113.50"
printf '%-10s' "from"; for d in $D; do printf '%-12s' "$(echo $d | cut -d: -f1,2 | sed 's/인터넷/inet/')"; done; echo
for s in inet web app db; do printf '%-10s' $s; for d in $D; do n=${d%%:*}; [ "$n" = "$s" ] || { [ $s = inet ] && [ $n = 인터넷 ]; } && { printf '%-12s' "."; continue; }; i=${d##*:}; p=$(echo $d | cut -d: -f2); ip netns exec $s timeout 0.6 bash -c "</dev/tcp/$i/$p" 2>/dev/null && r=OPEN || r="-"; printf '%-12s' $r; done; echo; done

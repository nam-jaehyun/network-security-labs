#!/bin/bash
# Pod마다 어디로 접속되는지 표로 보여 준다. OPEN 접속됨, - 접속 안 됨, DNS 이름을 찾지 못함, . 자기 자신. usage: ./reach.sh
cd "$(dirname "$0")"; S=svc.cluster.local; D="web:web.market.$S.:8443 app:app.market.$S.:8080 db:db.market.$S.:5432 pay:$(cat pay.ip):80 api:kubernetes.default.$S.:443"
printf '%-14s' from; for d in $D; do printf '%-6s' ${d%%:*}; done; echo
for s in market/web market/app market/db dev/probe; do printf '%-14s' $s
./k.sh exec -n ${s%/*} deploy/${s#*/} -- sh -c 'me=$1; shift; for d in "$@"; do n=${d%%:*}; h=${d#*:}; p=${h##*:}; h=${h%:*}
[ "$n" = "$me" ] && { printf "%-6s" .; continue; }
case $h in *.) a=$(nslookup -timeout=1 -retry=0 $h 2>/dev/null | awk "/^Address: /{print \$2}" | tail -1);; *) a=$h;; esac
[ -z "$a" ] && { printf "%-6s" DNS; continue; }; [ -z "$(/agnhost connect $a:$p --timeout=1s 2>&1)" ] && printf "%-6s" OPEN || printf "%-6s" -; done' sh ${s#*/} $D 2>/dev/null; echo; done

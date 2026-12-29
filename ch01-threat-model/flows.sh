#!/bin/bash
# 라우터를 지나간 새 연결을 모아 allow.txt(허용할 통신)와 비교한다. usage: ./flows.sh
dc() { docker compose exec -T "$@"; }
dc rt sh -c "rm -f /tmp/f.pcap; timeout 8 tcpdump -i any -w /tmp/f.pcap 'tcp[tcpflags] & (tcp-syn|tcp-ack) == tcp-syn' 2>/dev/null" &
sleep 1.5
for i in 1 2 3; do dc pc       curl -sk -m 2 https://www.market.example.com/ >/dev/null; done
for i in 1 2;   do dc outsider curl -sk -m 2 https://www.market.example.com/ >/dev/null; done
dc outsider curl -s  -m 2 http://www.market.example.com/ >/dev/null
dc web      curl -s  -m 1 http://172.16.20.30/           >/dev/null
wait
dc rt sh -c "tcpdump -nn -r /tmp/f.pcap 2>/dev/null" | awk '$3=="In" {split($5,a,"."); split($7,b,"."); sub(":","",b[5]);
  k=a[1]"."a[2]"."a[3]"."a[4]" -> "b[1]"."b[2]"."b[3]"."b[4]":"b[5]; n[k]++} END {for (k in n) print k, n[k]}' | sort |
while read -r src arrow dst cnt; do
  mark="목록에 없음"
  while read -r a b _; do case "$src $dst" in $a\ $b) mark="허용";; esac; done < <(grep -v '^#' allow.txt)
  printf '%-13s %s %-18s %s회  %s\n' "$src" "$arrow" "$dst" "$cnt" "$mark"
done

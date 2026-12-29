#!/bin/bash
# 직원 PC가 로그인하는 동안, 선택한 위치에서 캡처한 패킷 수와 보이는 정보를 출력한다.
# usage: ./watch.sh 위치(insider|rt|outsider) http|https
where=$1; proto=$2
[ -n "$where" ] && [ -n "$proto" ] || { echo "usage: $0 insider|rt|outsider http|https"; exit 1; }
dc() { docker compose exec -T "$@"; }
port=80; [ "$proto" = https ] && port=443
dc pc ping -c 1 -W 1 172.16.10.10 >/dev/null                      # 캡처 전에 ARP로 MAC 주소를 알아 두게 한다
dc "$where" sh -c "rm -f /tmp/w.pcap; timeout 4 tcpdump -i any -w /tmp/w.pcap 'tcp port $port' 2>/dev/null" &
sleep 1.5
dc pc curl -sk -d 'id=kim&pw=Spring2027' "$proto://www.market.example.com/login" >/dev/null
wait
n=$(dc "$where" sh -c "tcpdump -r /tmp/w.pcap 2>/dev/null | wc -l")
p=$(dc "$where" sh -c "tcpdump -A -r /tmp/w.pcap 2>/dev/null | grep -ao 'pw=[A-Za-z0-9]*' | head -1")
s=$(dc "$where" sh -c "tcpdump -A -r /tmp/w.pcap 2>/dev/null | grep -ao 'www.market.example.com' | head -1")
p=${p:-pw=-}
printf '%-9s %-6s packets=%-3s server=%-23s password=%s\n' "$where" "$proto" "$n" "${s:--}" "${p#pw=}"

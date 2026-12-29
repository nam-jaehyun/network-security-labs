#!/bin/bash
# 같은 하루를 담는 네 가지 방법의 크기를 비교한다. usage: ./size.sh day2
cd "$(dirname "$0")"; p=$(stat -c %s pcap/$1.pcap)
row() { python3 -c "import sys; n, p = int(sys.argv[2]), int(sys.argv[3]); print(f'{n / 1000:>9,.0f}KB  {n / p:6.1%}  {sys.argv[1]}')" "$1" $2 $p; }
row "PCAP" $p; row "Zeek 로그" $(cat log/$1/*.log | wc -c); row "Zeek 로그 (압축)" $(cat log/$1/*.log | gzip | wc -c); row "conn.log만 (압축)" $(gzip -c log/$1/conn.log | wc -c)

#!/bin/bash
# 핸드셰이크 메시지를 순서대로 보여 준다. usage: sudo ./hello.sh 1.2 | 1.3
cd "$(dirname "$0")"; f=/run/ns18/h.pcap; rm -f $f; v=${1/./_}; ip netns exec client tcpdump --immediate-mode -U -i eth0 -w - 'tcp port 443' >$f 2>/dev/null & sleep 1
ip netns exec client curl -s --cacert /run/ns18/ca.crt --tlsv$1 --tls-max $1 https://www.market.example.com/ >/dev/null; sleep 0.5; kill %1; wait 2>/dev/null
tshark -r $f -Y tls -T fields -e frame.time_relative -e ip.src -e _ws.col.Info 2>/dev/null | awk -F'\t' '{printf "%4.0fms  %s  %s\n", $1*1000, ($2=="172.16.10.50"?"클라이언트":"서버      "), $3}'

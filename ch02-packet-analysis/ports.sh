#!/bin/bash
# 한 주소가 몇 개의 포트에 접속을 시작했는지 센다. usage: ./ports.sh
./t.sh -Y 'tcp.flags.syn==1 && tcp.flags.ack==0' -T fields -e ip.src -e tcp.dstport |
  sort -u | awk '{n[$1]++; p[$1]=p[$1]" "$2} END {for (k in n) print k, n[k]"개 포트:"p[k]}' | sort

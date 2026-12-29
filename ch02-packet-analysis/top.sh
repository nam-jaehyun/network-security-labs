#!/bin/bash
# 누가 어디로 얼마나 보냈는지 많은 순서로 본다. usage: ./top.sh
./t.sh -Y 'tcp && ip.src==172.16.20.0/24' -T fields -e ip.src -e ip.dst -e tcp.dstport -e tcp.len |
  awk '{k=$1" -> "$2":"$3; b[k]+=$4; n[k]++} END {for (k in b) printf "%9d바이트 %4d개  %s\n", b[k], n[k], k}' | sort -rn | head -5

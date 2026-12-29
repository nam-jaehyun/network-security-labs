#!/bin/bash
# 새 연결을 시작한 시각과 앞 연결과의 간격을 본다. usage: ./beat.sh 출발지 목적지포트
./t.sh -Y "tcp.flags.syn==1 && tcp.flags.ack==0 && ip.src==$1 && tcp.dstport==$2" -T fields -e frame.time_relative |
  awk '{printf "%6.1f초  %s\n", $1, (NR>1 ? sprintf("앞과 %.1f초 차이", $1-p) : "처음"); p=$1}'

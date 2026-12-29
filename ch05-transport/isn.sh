#!/bin/bash
# 웹 서버에 다섯 번 접속하며, 서버가 정한 초기 순서 번호(ISN)를 모은다. usage: ./isn.sh
sudo timeout 4 ip netns exec web tcpdump -l -nn -t -S -i eth0 'tcp[13] == 18' 2>/dev/null | grep -oE 'seq [0-9]+' & sleep 1
for i in 1 2 3 4 5; do ./on.sh pc curl -s -o /dev/null http://172.16.10.10/; done; wait

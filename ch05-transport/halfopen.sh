#!/bin/bash
# 외부 호스트(outsider)가 연결을 시작만 하고 마지막 ACK를 보내지 않게 만든다. 20번만 시도한다. usage: ./halfopen.sh
./on.sh outsider nft 'add table ip deaf; add chain ip deaf in { type filter hook input priority 0; }; add rule ip deaf in tcp sport 80 tcp flags & (syn|ack) == syn|ack drop'
for i in $(seq 20); do ./on.sh outsider timeout 1 nc -w 1 172.16.10.10 80 </dev/null >/dev/null 2>&1 & done; wait
echo "SYN을 보내 연결을 20번 시작하고, 마지막 ACK는 보내지 않았다"

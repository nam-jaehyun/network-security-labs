#!/bin/bash
# 노출을 줄인다: 시험용 8080을 끄고, 담당자 없는 NAS를 분리하고, DB의 5432는 web에서만 접속하게 한다. usage: sudo ./close.sh
pkill -f 'service.py 8080' && echo "web: 8080 서비스를 껐다"
ip -n sw link set p-oldnas down && echo "oldnas(172.16.10.77): 스위치에서 분리했다"
ip netns exec db nft 'add table inet guard; add chain inet guard input { type filter hook input priority 0; }; add rule inet guard input tcp dport 5432 ip saddr != 172.16.10.10 drop' && echo "db: 5432는 web에서만 접속을 허용한다"

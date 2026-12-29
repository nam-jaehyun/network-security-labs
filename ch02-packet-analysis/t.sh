#!/bin/bash
# 라우터 컨테이너의 tshark로 샘플 파일을 읽는다. usage: ./t.sh [tshark 옵션…]
exec docker compose exec -T -u nobody rt tshark -n -r /samples/office.pcap "$@"

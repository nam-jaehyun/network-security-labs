#!/bin/bash
# 출발지 포트가 53번인 UDP 패킷을 한 개만 보내, 라우터의 규칙이 차단하는지 확인한다. usage: ./reflect.sh
./on.sh load bash -c 'echo sample | nc -u -w 1 -p 53 198.51.100.10 5000'; echo "출발지 포트가 53번인 UDP 패킷을 한 개 보냈다"

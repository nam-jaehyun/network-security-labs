#!/bin/bash
# user에서 하늘마켓(198.51.100.10)에 접속해 어느 라우터가 응답하는지 본다. usage: ./visit.sh
./on.sh user curl -s -m 3 --interface 192.0.2.10 http://198.51.100.10/ || echo "응답이 없다"

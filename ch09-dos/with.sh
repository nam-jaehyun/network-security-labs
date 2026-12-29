#!/bin/bash
# load가 부하를 거는 동안 사용자(pc)의 응답 시간을 측정한다. usage: ./with.sh <부하 경로> <동시 요청 수>
./on.sh load python3 measure.py $1 $2 6 | sed 's/^/load  /' & sleep 1.5; ./on.sh pc python3 measure.py / 1 3 | sed 's/^/pc    /'; wait

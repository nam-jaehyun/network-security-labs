#!/bin/bash
# 기기가 보고한 상태를 바꾸거나 계정을 비활성화한다. usage: sudo ./posture.sh laptop-kim patch_late 45 | laptop-kim disk false | disable lee | enable(모든 계정 활성화)
# patch_late: 필수 보안 업데이트가 배포된 뒤 적용하지 않고 지난 날수
P=/run/ns23; case $1 in disable) echo $2 >> $P/disabled; echo "$2 계정을 비활성화했다";; enable) rm -f $P/disabled; echo "모든 계정을 활성화했다";;
*) python3 -c "import json,sys; f='$P/posture.json'; d=json.load(open(f)); d['$1']['$2']=json.loads('$3'); json.dump(d,open(f,'w')); print('$1', d['$1'])";; esac

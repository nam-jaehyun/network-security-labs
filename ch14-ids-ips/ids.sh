#!/bin/bash
# 센서를 켠다. usage: sudo ./ids.sh watch | block | off
#   watch 사본을 보며 경고만 한다(IDS) / block 인라인에서 차단한다(IPS) / off 센서를 끈다
case $1 in watch|block|off) ;; *) echo "usage: sudo $0 watch|block|off"; exit 1;; esac
cd "$(dirname "$0")"; d=/run/ns14; [ -f $d/pid ] && kill -9 $(cat $d/pid) 2>/dev/null && sleep 0.5; rm -f $d/pid
ip netns exec rt nft delete table inet ips 2>/dev/null; rm -rf $d/log; mkdir -p $d/log; [ "$1" = off ] && { echo "센서를 껐다"; exit; }
cp local.rules $d/use.rules; [ "$1" = block ] && sed -i -E '/sid:100000[12]/s/^alert/drop/' $d/use.rules
opt="-c /etc/suricata/suricata.yaml -S $d/use.rules -l $d/log --set vars.address-groups.HOME_NET=172.16.10.0/24 --set unix-command.enabled=no --pidfile $d/pid -D"
if [ "$1" = watch ]; then ip netns exec sensor suricata $opt --af-packet=span0 >/dev/null 2>&1
else ip netns exec rt nft 'add table inet ips; add chain inet ips check { type filter hook forward priority 10; }; add rule inet ips check ip daddr 172.16.10.0/24 queue num 0 bypass; add rule inet ips check ip saddr 172.16.10.0/24 queue num 0 bypass'; ip netns exec rt suricata $opt -q 0 >/dev/null 2>&1; fi
for i in $(seq 20); do grep -q 'Engine started\|engine started' $d/log/suricata.log 2>/dev/null && { echo "센서: $1"; exit; }; sleep 0.5; done
echo "센서가 켜지지 않았다. $d/log/suricata.log를 확인한다"; exit 1

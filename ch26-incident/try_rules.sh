#!/bin/bash
# 새 탐지 규칙을 두 날의 pcap에 적용한다. 사건 당일에는 경고가 나오고 전날에는 나오지 않아야 한다. usage: ./try_rules.sh
cd "$(dirname "$0")"; for d in before case; do t=$(mktemp -d); suricata --runmode single -c /etc/suricata/suricata.yaml -S watch.rules -r pcap/$d.pcap -k none -l $t --set unix-command.enabled=no >/dev/null 2>&1; echo "== $d: 경고 $(wc -l < $t/fast.log)건"; python3 - $t <<'P'
import json, sys, collections
C = collections.Counter()
for l in open(sys.argv[1] + "/eve.json"):
    e = json.loads(l)
    if e["event_type"] == "alert": C[e["alert"]["signature_id"], e["alert"]["signature"], e["src_ip"], e["dest_ip"]] += 1
for k, n in sorted(C.items()): print(" ", *k[:2], "|", k[2], "→", k[3], f"{n}번")
P
rm -rf $t; done

#!/bin/bash
# 센서가 남긴 경고를 한 줄씩 보여 준다. usage: sudo ./alerts.sh
sleep 1.5; python3 - <<'P'
import json
for l in open("/run/ns14/log/eve.json", encoding="utf-8"):
    e = json.loads(l)
    if e["event_type"] == "alert": print(e["timestamp"][11:19], e["alert"]["action"], e["alert"]["signature_id"], e["alert"]["signature"], "|", e["src_ip"], "→", f'{e["dest_ip"]}:{e.get("dest_port", "")}')
P

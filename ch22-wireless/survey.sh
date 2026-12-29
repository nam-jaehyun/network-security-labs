#!/bin/bash
# 노트북으로 주변 AP를 스캔해 허용 목록(allowed.csv)과 비교한다. usage: sudo ./survey.sh
cd "$(dirname "$0")"; ip netns pids sta | xargs -r kill 2>/dev/null; sleep 0.5; ip -n sta link set wlan0 up; sleep 0.5; ip netns exec sta python3 survey_ap.py

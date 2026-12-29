"""주변 AP를 스캔해 허용 목록(allowed.csv)과 비교한다. usage: sudo ./survey.sh"""
import csv, re, subprocess
ok = {r["bssid"]: r for r in csv.DictReader(open("allowed.csv"))}; names = {r["ssid"] for r in ok.values()}
out = subprocess.run(["iw", "dev", "wlan0", "scan"], capture_output=True, text=True).stdout
for b in re.split(r"(?m)^BSS ", out)[1:]:
    m = b[:17]; s = re.search(r"SSID: (.*)", b); s = s[1] if s else "?"; ch = re.search(r"primary channel: (\d+)", b) or re.search(r"channel (\d+)", b); au = re.search(r"Authentication suites: (.*)", b); au = au[1].strip() if au else "없음"
    j = "등록된 AP" if m in ok else "비인가 AP: 사내 SSID를 쓴다" if s in names else "목록에 없는 AP"
    print(f"{m}  {s:<13} 채널 {ch[1] if ch else '?':<2} {au}  {j}")

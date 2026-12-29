#!/bin/bash
# 프린터가 DHCP로 주소를 요청하고, 어느 서버의 응답을 받았는지 보여 준다(실제 주소는 바꾸지 않는다). usage: ./ask.sh
cat > /tmp/ns3-udhcpc <<'S'
#!/bin/sh
[ "$1" = bound ] && echo "받은 주소 $ip, 기본 게이트웨이 $router, 응답한 서버 $serverid"; exit 0
S
chmod +x /tmp/ns3-udhcpc
sudo ip netns exec printer busybox udhcpc -i eth0 -f -q -n -t 3 -T 2 -s /tmp/ns3-udhcpc 2>/dev/null || echo "응답이 없다"

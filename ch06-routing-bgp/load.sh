#!/bin/bash
# isp 라우터에 conf 폴더의 설정 조각을 추가한다. usage: ./load.sh filter | rpki
sudo ip netns exec isp vtysh -N isp -f conf/$1.conf && echo "conf/$1.conf 추가 완료"; sleep 4

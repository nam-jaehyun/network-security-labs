#!/bin/bash
# 두 게이트웨이의 IKE 데몬(strongSwan)을 관리한다. usage: sudo ./vpn.sh start [psk|algo|trap] | up | cut | sa | log <gw1|gw2> [줄 수]
#   start psk  : 매장 쪽 사전 공유 키를 틀리게 / start algo : 매장 쪽 암호를 다르게 / start trap : 터널이 없어도 정책을 남겨 평문 유출을 막는다
cd "$(dirname "$0")"; P=/var/tmp/ns20; sw() { g=$1; shift; swanctl "$@" --uri unix://$P/$g/run/charon.vici; }
conf() { # 이름, 자기 주소, 자기 내부망, 상대 주소, 상대 내부망, 사전 공유 키, IKE 암호 조합, 시작 방식, 상대 이름
mkdir -p $P/$1/run; cat > $P/$1/swanctl.conf <<C
connections {
  market {
    version = 2
    local_addrs = $2
    remote_addrs = $4
    proposals = $7
    dpd_delay = 5s
    local {
      auth = psk
      id = $1.market.example.com
    }
    remote {
      auth = psk
      id = $9.market.example.com
    }
    children {
      shop {
        local_ts = $3
        remote_ts = $5
        esp_proposals = aes256gcm16-x25519
        $8
      }
    }
  }
}
secrets {
  ike-1 {
    secret = "$6"
  }
}
C
cat > $P/$1/strongswan.conf <<C
charon {
  retransmit_tries = 2
  retransmit_timeout = 1.5
  plugins {
    kernel-libipsec {
      load = no
    }
    vici {
      socket = unix:///run/charon.vici
    }
  }
  filelog {
    f {
      path = /run/ike.log
      default = 1
      time_format = %H:%M:%S
      flush_line = yes
    }
  }
}
C
}
case $1 in
start) for n in gw1 gw2; do ip netns pids $n | xargs -r kill -9 2>/dev/null; ip -n $n xfrm state flush; ip -n $n xfrm policy flush; done; sleep 0.3
k=$(openssl rand -base64 24); k2=$k; a2=aes256gcm16-prfsha256-x25519; t=""; [ "$2" = psk ] && k2=wrong; [ "$2" = algo ] && a2=aes128-sha1-modp1024; [ "$2" = trap ] && t="start_action = trap"
conf gw1 203.0.113.10 172.16.20.0/24 198.51.100.10 172.16.30.0/24 "$k" aes256gcm16-prfsha256-x25519 "$t" gw2; conf gw2 198.51.100.10 172.16.30.0/24 203.0.113.10 172.16.20.0/24 "$k2" $a2 "$t" gw1
grep -q nat <<< "$(ip netns exec inet nft list tables)" && sed -i 's/remote_addrs = 198.51.100.10/remote_addrs = %any/' $P/gw1/swanctl.conf
for n in gw1 gw2; do rm -rf $P/$n/run; mkdir -p $P/$n/run; ip netns exec $n unshare -m bash -c "mount --bind $P/$n/run /run; mount --make-rprivate /; exec env STRONGSWAN_CONF=$P/$n/strongswan.conf aa-exec -p unconfined -- /usr/lib/ipsec/charon" >/dev/null 2>&1 & done; sleep 1.5
for n in gw1 gw2; do aa-exec -p unconfined -- swanctl --load-all --noprompt --file $P/$n/swanctl.conf --uri unix://$P/$n/run/charon.vici 2>&1 | grep -v 'opening directory' | grep -iE 'fail|error'; done; echo "두 게이트웨이에서 IKE를 켰다${2:+ ($2)}";;
up) aa-exec -p unconfined -- swanctl --initiate --child shop --timeout 12 --uri unix://$P/gw2/run/charon.vici 2>/dev/null | grep -E 'generating|parsed|received [A-Z]|established|NAT|giving' | sed -E 's/^\[[A-Z]*\] //; s/ N\((NATD|FRAG|HASH|REDIR|CHDLESS|MULT|INIT_CONTACT|MOBIKE|ADD_4|EAP|MSG)[A-Z0-9_]*\)//g; s/generating (.*) request ([0-9]) /보냄 \1 \2 /; s/parsed (.*) response ([0-9]) /받음 \1 \2 /; s/\[gw[12]\.market\.example\.com\]//g; s/ established with SPIs/ SPIs/' | cut -c1-120;;     # 부가 알림(N)과 게이트웨이의 ID는 빼고, 긴 문구는 줄여서 보여 준다
cut) aa-exec -p unconfined -- swanctl --terminate --ike market --force --uri unix://$P/gw1/run/charon.vici 2>&1 | tail -1;;
sa) aa-exec -p unconfined -- swanctl --list-sas --uri unix://$P/gw1/run/charon.vici;;
log) tail -${3:-15} $P/$2/run/ike.log;;
esac

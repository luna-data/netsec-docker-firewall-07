#!/bin/sh
set -eu

# SSH 통합은 3번 팀원의 설정 파일이 연결되었을 때만 활성화한다.
# 별도 설정 전에는 Nginx + iptables만 실행할 수 있다.
ENABLE_SSH="${ENABLE_SSH:-0}"

if [ "$ENABLE_SSH" = "1" ]; then
    SSH_CONFIG="/etc/ssh/sshd_config.team"
    if [ ! -r "$SSH_CONFIG" ]; then
        echo "ERROR: SSH가 활성화됐지만 3번 팀원의 sshd_config가 연결되지 않았습니다." >&2
        exit 1
    fi

    # 호스트 키는 이미지 빌드 시 생성하지 않고 컨테이너 실행 시 생성한다.
    mkdir -p /run/sshd
    ssh-keygen -A
    /usr/sbin/sshd -t -f "$SSH_CONFIG"
fi

# 방화벽 규칙이 정상 적용되어야 서비스를 실행한다.
sh /usr/local/bin/firewall.sh

if [ "$ENABLE_SSH" = "1" ]; then
    /usr/sbin/sshd -f "$SSH_CONFIG"
fi

# Nginx는 포그라운드에서 실행해 컨테이너를 유지한다.
exec nginx -g 'daemon off;'

#!/bin/sh
set -eu

# ======================================
# Docker 방화벽 접근통제 설정
# ======================================

# 관리자 IP는 실행 환경에서 전달받음
ADMIN_IP="${ADMIN_IP:-}"

# 관리자 IP가 누락되었으면 규칙을 적용하지 않고 종료
if [ -z "$ADMIN_IP" ]; then
    echo "ERROR: 관리자 허용 IP(ADMIN_IP)가 설정되지 않았습니다."
    exit 1
fi

# 위험한 전체 허용 주소 사용 방지
if [ "$ADMIN_IP" = "0.0.0.0/0" ]; then
    echo "ERROR: 전체 IP를 관리자로 허용할 수 없습니다."
    exit 1
fi

# INPUT 기본 정책: 차단
iptables -P INPUT DROP
iptables -F INPUT

# 1. 컨테이너 내부 통신 허용
iptables -A INPUT -i lo -j ACCEPT

# 2. 이미 연결된 통신의 응답 허용
iptables -A INPUT -m conntrack \
    --ctstate ESTABLISHED,RELATED -j ACCEPT

# 3. HTTP 웹서비스 허용
iptables -A INPUT -p tcp --dport 80 -j ACCEPT

# 4. 지정된 관리자 IP에만 SSH 허용
if [ -n "$ADMIN_IP" ]; then
    iptables -A INPUT \
        -p tcp \
        -s "$ADMIN_IP" \
        --dport 22 \
        -j ACCEPT
fi

# 5. 그 외 모든 INPUT 접근 차단
iptables -A INPUT -j DROP

# 적용 결과 출력
echo "=== 방화벽 규칙 ==="
iptables -L INPUT -n -v --line-numbers

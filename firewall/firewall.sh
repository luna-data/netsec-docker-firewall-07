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

# 관리 접속은 단일 IPv4 주소(또는 /32)만 허용
# CIDR 대역 전체 허용(예: 0/0, 192.168.0.0/24) 방지
case "$ADMIN_IP" in
    */32) ADMIN_HOST="${ADMIN_IP%/32}" ;;
    */*) echo "ERROR: ADMIN_IP에는 단일 IPv4 주소 또는 /32만 사용할 수 있습니다." >&2; exit 1 ;;
    *) ADMIN_HOST="$ADMIN_IP" ;;
esac

case "$ADMIN_HOST" in
    *[!0-9.]*|.*|*.|*..*|"")
        echo "ERROR: 올바른 IPv4 주소를 입력하세요." >&2
        exit 1
        ;;
esac

old_ifs=$IFS
IFS=.
set -- $ADMIN_HOST
IFS=$old_ifs
if [ "$#" -ne 4 ]; then
    echo "ERROR: IPv4 주소는 점으로 구분된 숫자 4개여야 합니다." >&2
    exit 1
fi
for octet do
    if [ "$octet" -gt 255 ]; then
        echo "ERROR: IPv4 주소의 각 숫자는 0~255여야 합니다." >&2
        exit 1
    fi
done
if [ "$ADMIN_HOST" = "0.0.0.0" ]; then
    echo "ERROR: 관리자 주소로 0.0.0.0을 사용할 수 없습니다." >&2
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
iptables -A INPUT \
    -p tcp \
    -s "$ADMIN_IP" \
    --dport 22 \
    -j ACCEPT

# 5. 그 외 모든 INPUT 접근 차단
iptables -A INPUT -j DROP

# 적용 결과 출력
echo "=== 방화벽 규칙 ==="
iptables -L INPUT -n -v --line-numbers

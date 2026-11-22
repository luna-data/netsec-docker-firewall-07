# Ubuntu 24.04 기반 방화벽 컨테이너
FROM ubuntu:24.04

# 필요한 프로그램 설치
# iptables: 방화벽 규칙 관리
# iproute2: 네트워크 설정 확인
# nginx: 웹서버로 요청 전달

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    iptables \
    iproute2 \
    nginx \
    && rm -rf /var/lib/apt/lists/*

# Ubuntu의 기본 Nginx 사이트 설정 제거
RUN rm -f /etc/nginx/sites-enabled/default

# 작성한 Nginx 설정 파일 복사
COPY nginx.conf /etc/nginx/conf.d/firewall-proxy.conf

# 기존 방화벽 규칙 파일 복사
COPY firewall.sh /usr/local/bin/firewall.sh

# HTTP 80번 포트 사용
EXPOSE 80

# 방화벽 규칙 적용 후 Nginx 실행
CMD ["sh", "-c", "sh /usr/local/bin/firewall.sh && exec nginx -g 'daemon off;'"]
# Ubuntu 24.04 기반 방화벽 및 HTTP 프록시 컨테이너
FROM ubuntu:24.04

# iptables: 접근 제어 / nginx: HTTP 프록시 / openssh-server: 관리자 SSH
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        iptables \
        iproute2 \
        nginx \
        openssh-server \
        passwd \
    && rm -rf /var/lib/apt/lists/*

# 기본 Nginx 사이트 제거 및 관리자 계정 준비 (비밀번호는 실습 시 별도 설정)
RUN rm -f /etc/nginx/sites-enabled/default && \
    useradd --create-home --shell /bin/bash fwadmin && \
    rm -f /etc/ssh/ssh_host_*

COPY nginx.conf /etc/nginx/conf.d/firewall-proxy.conf
COPY firewall.sh /usr/local/bin/firewall.sh
COPY start.sh /usr/local/bin/start.sh

# TCP 22는 3번 팀원의 SSH 설정이 마운트되고 ENABLE_SSH=1일 때 사용
EXPOSE 80 22

CMD ["sh", "/usr/local/bin/start.sh"]

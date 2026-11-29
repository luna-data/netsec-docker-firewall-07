# netsec-docker-firewall-07
# Docker 기반 안전한 Linux 웹서버 구축

## 1. 프로젝트 개요

Docker를 활용하여 방화벽과 웹서버를 독립적인 컨테이너로 구성하고,
iptables와 Nginx, OpenSSH를 이용하여 안전한 웹서비스 환경을 구축한다.

### 구축 목표

- 방화벽 및 웹서버 컨테이너 분리
- TCP 80 기반 HTTP 웹서비스 제공
- Default DROP 기반 네트워크 접근제어
- Nginx 리버스 프록시를 통한 내부 웹서버 연결
- 관리자 IP 및 계정·비밀번호 기반 SSH 접근통제

## 2. 구축 환경 및 사용 기술

| 기술 | 사용 목적 |
|---|---|
| VirtualBox | 가상 머신 실행 환경 |
| Ubuntu Linux | Linux 기반 시스템 구축 |
| Docker Compose | 컨테이너 및 네트워크 관리 |
| iptables | 패킷 필터링 및 접근제어 |
| Nginx | 웹서비스 제공 및 리버스 프록시 |
| OpenSSH | 관리자 원격 접속 및 인증 |
| HTML/CSS | 정적 웹페이지 구현 |

## 3. 시스템 구성

### 네트워크 구성

| 구분 | IP 주소 및 대역 |
|---|---|
| Outside Network | 172.20.0.0/24 |
| Inside Network | 172.30.0.0/24 |
| Firewall (Outside) | 172.20.0.2 |
| Firewall (Inside) | 172.30.0.2 |
| Web Server | 172.30.0.10 |

### HTTP 요청 전달 과정

```mermaid
flowchart LR
    U[사용자 Browser]
    subgraph VM[Ubuntu VM - Docker]
        subgraph FW[Firewall Container]
            F[iptables]
            N[Nginx Reverse Proxy]
        end
        W[Web Container]
    end
    U -->|TCP 80| F
    F -->|ACCEPT| N
    N -->|proxy_pass| W
```

### 관리자 SSH 접근 과정

```mermaid
flowchart LR
    A[관리자] -->|TCP 2222 → 22| F{관리자 IP 확인}
    F -->|허용| S{SSH 사용자 인증}
    F -->|미허용| D[DROP]
    S -->|인증 성공| L[fwadmin 로그인]
    S -->|인증 실패| R[접근 거부]
```

## 4. 프로젝트 파일 구성

```text
secure-web/
├── docker-compose.yml
├── .env
├── .gitignore
├── README.md
├── firewall/
│   ├── Dockerfile
│   ├── firewall.sh
│   ├── nginx.conf
│   └── start.sh
├── ssh/
│   ├── sshd_config
│   └── README.md
└── web/
    └── html/
        └── index.html
```

| 파일 | 주요 역할 |
|---|---|
| docker-compose.yml | 컨테이너 및 네트워크 구성 |
| Dockerfile | 방화벽 실행 환경 구축 |
| firewall.sh | 관리자 IP 검증 및 접근제어 규칙 설정 |
| nginx.conf | 내부 웹서버로 HTTP 요청 전달 |
| start.sh | 방화벽 및 서비스 실행 순서 관리 |
| sshd_config | 관리자 SSH 인증 정책 설정 |
| index.html | 정적 웹페이지 구현 |
| .env | 관리자 IP 환경변수 관리 |
| .gitignore | 환경변수 파일 업로드 방지 |

## 5. 주요 구현 기능

### 5.1 컨테이너 및 네트워크 분리

- 방화벽과 웹서버를 독립적인 컨테이너로 구성
- outside와 inside 네트워크 분리
- 웹서버의 호스트 포트 미공개
- internal 설정을 통한 내부 네트워크 격리
- 웹페이지 및 SSH 설정 파일 읽기 전용 마운트

### 5.2 방화벽 접근제어

iptables의 INPUT 기본 정책을 DROP으로 설정하고,
필요한 통신만 명시적으로 허용한다.

| 접근 조건 | 정책 |
|---|---|
| 루프백 통신 | ACCEPT |
| ESTABLISHED, RELATED | ACCEPT |
| TCP 80 HTTP | ACCEPT |
| 관리자 IP의 TCP 22 SSH | ACCEPT |
| 기타 수신 패킷 | DROP |

### 5.3 Nginx 리버스 프록시

방화벽 컨테이너에서 HTTP 요청을 수신하고,
내부 웹서버로 전달한다.

```nginx
location / {
    proxy_pass http://web:80;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
}
```

### 5.4 관리자 IP 유효성 검증

- ADMIN_IP 필수 입력 확인
- 단일 IPv4 주소 또는 /32만 허용
- IPv4 주소 형식 및 옥텟 범위 검증
- 0.0.0.0 사용 금지
- 검증 실패 시 실행 중단

### 5.5 관리자 SSH 인증

관리자 IP 접근 제한과 계정·비밀번호 인증을 적용한다.

```text
Port 22
PermitRootLogin no
PermitEmptyPasswords no
PasswordAuthentication yes
AuthenticationMethods password
AllowUsers fwadmin
DisableForwarding yes
```

- fwadmin 관리자 계정만 로그인 허용
- root 직접 로그인 금지
- 빈 비밀번호 인증 금지
- SSH 포워딩 기능 비활성화
- 관리자 비밀번호의 소스코드 내 저장 방지

### 5.6 서비스 실행 순서

1. SSH 설정 파일 확인
2. SSH 호스트 키 생성 및 설정 검증
3. 관리자 IP 검증 및 방화벽 규칙 적용
4. SSH 서비스 실행
5. Nginx 서비스 실행

### 5.7 웹페이지 구현

- nginx:alpine 공개 이미지 사용
- HTML/CSS 기반 정적 웹페이지 구현
- UTF-8 인코딩 및 viewport 설정
- 외부 리소스 및 JavaScript 미사용
- 웹 요청 전달 과정 및 보안 구성 시각화

## 6. 실행 방법

### 6.1 관리자 IP 설정

프로젝트 최상위 경로에 `.env` 파일을 생성한다.

```env
ADMIN_IP=관리자_IP_주소
```

ADMIN_IP는 방화벽 컨테이너에서 확인되는
관리자 연결의 출발지 IPv4 주소로 설정한다.

### 6.2 컨테이너 실행

```bash
docker compose up -d --build
```

### 6.3 관리자 비밀번호 설정

```bash
docker compose exec -u root firewall passwd fwadmin
```

관리자 비밀번호는 소스코드에 저장하지 않고 직접 설정한다.

### 6.4 컨테이너 및 네트워크 확인

```bash
docker compose ps
docker network ls
```

### 6.5 웹서비스 접속

브라우저에서 다음 주소로 접속한다.

```text
http://서버_IP
```

HTTP 응답 확인:

```bash
curl -I http://127.0.0.1:80
```

### 6.6 관리자 SSH 접속

```bash
ssh -p 2222 fwadmin@서버_IP
```

### 6.7 방화벽 규칙 확인

```bash
docker compose exec firewall iptables -L INPUT -n -v --line-numbers
```

### 6.8 컨테이너 종료

```bash
docker compose down
```

## 7. 기능 검증

| 검증 항목 | 기대 결과 |
|---|---|
| 방화벽 및 웹서버 컨테이너 실행 | 정상 실행 |
| TCP 80 웹서비스 접근 | HTTP 200 OK |
| 미허용 포트 접근 | 접근 차단 |
| 미허용 IP의 SSH 접근 | 연결 차단 |
| 허용 IP의 SSH 접근 | 인증 단계 진입 |
| 잘못된 비밀번호 입력 | 인증 실패 |
| 올바른 비밀번호 입력 | 로그인 성공 |
| root 계정 SSH 접근 | 로그인 거부 |

## 8. 구축 결과

- Docker 기반 방화벽 및 웹서버 분리
- 내부 웹서버 직접 노출 제한
- iptables 기반 패킷 접근제어
- Nginx 기반 HTTP 요청 중계
- 관리자 IP 및 사용자 인증 기반 접근통제

## 9. 팀원

**네트워크 보안 7조**

김홍빈 · 정예은 · 정유진 · 박미소 · 윤가람

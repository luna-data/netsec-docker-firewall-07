# Firewall 컨테이너

Docker 기반 Linux 웹서버 프로젝트에서 **방화벽 및 HTTP 요청 전달**을 담당하는 구성입니다.

> 이 README는 `firewall/` 폴더의 구현 내용만 설명합니다. 프로젝트 전체 실행 방법과 팀 통합 안내는 추후 루트 `README.md`에 정리합니다.

## 1. 구현 기능

- `iptables`의 `INPUT` 기본 정책을 `DROP`으로 설정하고, 허용되지 않은 접근을 차단합니다.
- HTTP(`TCP 80`) 접근을 허용합니다.
- 지정된 `ADMIN_IP`에서 오는 SSH(`TCP 22`) 접근만 허용합니다.
- `ADMIN_IP`가 비어 있거나 `0.0.0.0/0`이면 실행을 중단합니다.
- Nginx 리버스 프록시로 HTTP 요청을 내부 웹서버(`web:80`)에 전달합니다.
- SSH 설정이 연결되고 `ENABLE_SSH=1`이면 SSH 서비스를 함께 실행합니다.

**적용 범위:** `iptables`의 `INPUT` 규칙은 *방화벽 컨테이너로 들어오는 트래픽*을 제어합니다. Docker 호스트나 다른 컨테이너 전체의 통신을 자동으로 차단하지는 않습니다.

## 2. 파일 구성

| 파일 | 역할 |
| --- | --- |
| `Dockerfile` | Ubuntu 24.04 기반 이미지에 `iptables`, Nginx, OpenSSH 등을 설치하고 `fwadmin` 계정을 생성합니다. |
| `firewall.sh` | HTTP 허용, 관리자 IP별 SSH 허용, 그 외 INPUT 차단 규칙을 적용합니다. |
| `nginx.conf` | 방화벽의 TCP 80 요청을 내부 웹서버 `web:80`으로 전달합니다. |
| `start.sh` | SSH 설정 확인(활성화 시) → 방화벽 규칙 적용 → SSH(활성화 시)·Nginx 실행 순서로 시작합니다. |
| `README.md` | 방화벽 구성과 통합 시 확인할 설정을 설명합니다. |

## 3. 환경변수

| 변수 | 설정 | 설명 |
| --- | --- | --- |
| `ADMIN_IP` | **필수** | SSH 관리 접속을 허용할 출발지 IP 또는 CIDR. 예: `192.0.2.10/32`(설명용 주소) |
| `ENABLE_SSH` | 선택, 기본값 `0` | `1`로 설정하면 외부에서 연결된 SSH 설정 파일을 검사한 뒤 SSH 서버를 실행합니다. |

실제 관리자 IP는 학교 실습 환경에서 확인한 후 설정합니다. 관리자 비밀번호는 이미지나 Git 저장소에 기록하지 않습니다.

## 4. 통합 시 확인할 설정

### 웹서버 연결

현재 `nginx.conf`의 대상은 다음과 같습니다.

```nginx
proxy_pass http://web:80;
```

- 웹서버의 Docker Compose **서비스명이 `web`이 아니면** `web`을 실제 서비스명으로 수정합니다.
- 웹서버의 **컨테이너 내부 포트가 80이 아니면** `:80`을 실제 내부 포트로 수정합니다.
- 방화벽과 웹서버는 동일한 Docker 네트워크에 연결해야 합니다.
- 웹서버를 외부 `ports`로 직접 공개하지 않아야 방화벽을 경유하는 구조를 유지할 수 있습니다.
- 방화벽 컨테이너에는 `iptables` 실행을 위한 `NET_ADMIN` 권한이 필요합니다.

### SSH 관리자 연결

- `Dockerfile`에서 `fwadmin` 계정을 생성하지만 **비밀번호는 설정하지 않습니다**. 관리자 인증 정보 설정은 별도로 필요합니다.
- `start.sh`에서 SSH를 켜려면 `ENABLE_SSH=1`을 설정하고 SSH 구성 파일을 컨테이너의 `/etc/ssh/sshd_config.team` 위치로 읽기 전용 마운트해야 합니다.
- 현재 방화벽 규칙의 SSH 내부 포트는 **22번**입니다. SSH 서버의 내부 포트가 달라지면 `firewall.sh`의 `--dport 22`를 변경합니다.
- 호스트 포트만 변경하는 경우(예: `2222:22`)에는 방화벽의 내부 포트 `22`를 바꾸지 않습니다.

## 5. 통합 후 점검 명령

아래 명령은 Docker Compose에서 서비스명을 `firewall`로 정하고 전체 환경을 구성한 이후, **프로젝트 루트 디렉터리**에서 실행합니다.

```bash
# 컨테이너 실행 상태 및 로그 확인
docker compose ps
docker compose logs firewall

# 방화벽 규칙과 패킷 카운터 확인
docker compose exec firewall iptables -L INPUT -n -v --line-numbers

# Nginx 설정 검사
docker compose exec firewall nginx -t

# HTTP 접속 검사 (실행 환경에 맞게 대상 주소 변경)
curl -I http://localhost:80
```

SSH를 활성화한 경우에는 관리자 IP의 접속 성공, 미허용 IP의 접속 차단, 잘못된 비밀번호의 인증 실패를 별도로 확인해야 합니다. Docker 환경에 따라 컨테이너가 인식하는 출발지 IP가 실제 클라이언트 IP와 다를 수 있으므로 실제 실습실 환경에서 검증합니다.

## 6. 진행 상태

- **구현:** 방화벽 규칙, 관리자 IP 누락 검증, HTTP 프록시 설정, SSH 실행 연동 준비
- **미검증:** 실제 Docker Compose 통합, 학교 PC에서의 HTTP 연결, 관리자 SSH 허용·차단 테스트

# 방화벽 관리자 SSH 접속

관리자 계정은 `fwadmin`이다. 방화벽 컨테이너 내부 SSH 포트는 TCP 22이며, 현재 Compose의 `2222:22` 매핑을 사용하면 학교 PC 외부에서는 TCP 2222로 접속한다.

## 통합 후 실행

1. 방화벽의 `Dockerfile`과 `start.sh`가 포함된 통합 브랜치에서 작업한다. 현재 방화벽 이미지는 OpenSSH를 설치하고 `fwadmin` 계정을 생성한다.
2. Compose의 `firewall` 서비스에 `ENABLE_SSH=1`을 전달하고, 저장소의 `./ssh/sshd_config`를 컨테이너의 `/etc/ssh/sshd_config.team`에 읽기 전용으로 연결한다. `ADMIN_IP`에는 방화벽이 실제로 보는 관리자 클라이언트의 IPv4를 지정한다.
3. 프로젝트 루트에서 컨테이너를 빌드하고 실행한 뒤, 방화벽 컨테이너가 실행 중인지 확인한다.

   ```sh
   docker compose up -d --build
   docker compose ps firewall
   ```

   방화벽이 실행되지 않으면 `docker compose logs firewall`에서 설정 파일 경로, `ADMIN_IP`, SSH 설정 오류를 확인한다.

4. 실행 중인 방화벽 컨테이너에서 실습용 비밀번호를 설정한다.

   ```sh
   docker compose exec -u root firewall passwd fwadmin
   ```

   비밀번호는 터미널 프롬프트에 직접 입력한다. Git, Dockerfile, 환경 변수 파일, 영상에 기록하지 않는다. 컨테이너를 삭제하거나 재생성하면 비밀번호를 다시 설정한다.

## 통합 테스트

관리자 PC와 일반 사용자 PC에서 같은 명령을 사용한다. `<학교_PC_IP>`는 Docker Compose를 실행한 PC의 실제 주소로 바꾼다.

```sh
ssh -o ConnectTimeout=5 -p 2222 fwadmin@<학교_PC_IP>
```

| 접속 위치와 입력 | 기대 결과 |
| --- | --- |
| 허용 IP에서 올바른 비밀번호 입력 | 로그인 성공. 로그인 후 `whoami`를 실행하면 `fwadmin`이 표시된다. |
| 같은 허용 IP에서 틀린 비밀번호 입력 | SSH 서버에는 도달하고 비밀번호 인증에서 실패한다. |
| 미허용 IP에서 접속 시도 | 비밀번호 입력 단계 전에 차단된다. |

허용·미허용 클라이언트가 방화벽에서 같은 출발지 IP로 보이면 두 경우를 구분할 수 있는 테스트 위치에서 다시 확인한다. 차단 결과를 확인할 때는 `docker compose exec -u root firewall iptables -L INPUT -n -v --line-numbers`로 방화벽 규칙의 패킷 카운터도 함께 확인한다.

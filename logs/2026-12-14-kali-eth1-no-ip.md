# [2026-12-14] Kali VM의 격리망 카드(eth1)에 IP가 붙지 않음

> 공개 저장소이므로 IP 주소는 `<KALI_IP>`, `<LAB_SUBNET>` 등으로 가렸습니다.

## 1. 상황
- **주차/목표**: 1주차 - 공격용 VM(Kali)과 공격 대상 VM(Ubuntu 24.04)을 외부와 분리된 Host-only 네트워크에 구성
- **작업**: Vagrantfile로 `vagrant up kali` 실행 후, VM 안에서 네트워크 상태 관찰

## 2. AI에게 한 요청
- **사용한 AI**: Claude (Opus 5.5)
- **프롬프트** (설계 결정을 전달하고 Vagrantfile 작성을 요청한 메시지):
  ```
  1. 브라우저로도 확인하고싶어.
  2. 방화벽 설정해볼래. 실제로 라우팅이 더 재미있기는 하지만, 방화벽 한다고 라우팅 못하는건 아니잖아? ...
  ```

## 3. AI의 답과 틀린 지점
- **AI의 답**: 각 VM에 아래처럼 `private_network`만 지정하면 격리망 IP가 붙는다는 전제로 Vagrantfile을 작성함
  ```ruby
  k.vm.box = "kalilinux/rolling"
  k.vm.network "private_network", ip: S["kali_ip"]
  ```
- **틀린 지점**: Ubuntu VM에는 IP가 정상적으로 붙었지만, **Kali VM의 eth1에는 IPv4 주소가 붙지 않음.** AI는 box가 네트워크를 어떤 방식으로 관리하는지 확인하지 않고, 모든 OS에서 Vagrant가 알아서 설정해 줄 것이라고 가정함

## 4. 틀린 것을 알아차린 방법
| 확인 | 결과 | 해석 |
|---|---|---|
| `ip -br a` | eth1 `UP`, IPv6 링크 로컬 주소만 있고 IPv4 없음 | 카드는 켜져 있지만 IP만 없음 |
| `ip route` | `default` 경로 2개(metric 100, 1024)가 모두 eth0(NAT) | eth0을 관리하는 주체가 둘일 가능성 |
| `cat /etc/network/interfaces`, `ls /etc/network/interfaces.d/` | `<KALI_IP>` 설정 없음, 디렉터리 비어 있음 | Vagrant가 데비안 방식 설정 파일에 IP를 쓰지 않음 |
| `systemctl status NetworkManager` | `active (running)` | Kali의 네트워크는 NetworkManager가 관리 |
| NetworkManager 로그 | `dhcp4 (eth1): activation ...` → `Activation: failed` → `no lease` | NM이 eth1에서 DHCP를 시도했다가 실패 |

## 5. 원인 분석
- **분류**: 맥락 부족
- Kali는 데비안 계열이지만 데스크톱 OS라서 **NetworkManager**가 네트워크를 관리한다.
- Vagrant는 Kali에 고정 IP를 넣어주지 못했고, 주인 없이 남은 eth1을 NetworkManager가 DHCP로 설정하려 했다.
- 고정 IP를 쓰는 Host-only 네트워크에는 DHCP 서버가 없으므로 실패 → IP 없음.
- AI는 box의 네트워크 관리 방식(넷플랜 / ifupdown / NetworkManager)을 확인하지 않고 Vagrantfile을 작성했다.

## 6. 해결 과정
1. `nmcli help`로 구조 파악: **device(랜카드)** 에 **connection(연결 프로필)** 을 씌우는 구조
2. `nmcli device status` → eth1 `disconnected` 확인, `nmcli connection show` → NM이 자동 생성한 `Wired connection 2` 확인
3. 자동 생성된 연결 이름은 재구축 시 바뀔 수 있으므로, **이름을 정한 전용 연결(`lab-net`)을 새로 만들기로 함**
4. ❌ 실패: `ipv4.method static` → nmcli는 수동 설정을 `static`이 아니라 **`manual`** 로 부름
5. ✅ 성공:
   ```bash
   sudo nmcli connection add type ethernet ifname eth1 con-name lab-net \
     ipv4.method manual ipv4.addresses <KALI_IP>/24 \
     ipv6.method disabled
   sudo nmcli connection up lab-net
   ```
   - eth1에 `<KALI_IP>/24` 할당, `<LAB_SUBNET> dev eth1` 경로 생성
   - **게이트웨이는 넣지 않음** → `default` 경로가 늘어나지 않음 (격리망은 VM끼리만 통신하면 되므로)
6. 수동 설정은 `vagrant destroy` 시 사라지므로 `provision/kali.sh`로 옮김
   - IP는 깃허브에 올라가지 않도록 Vagrantfile이 `settings.yml`에서 읽어 환경 변수로 전달
   - `ipv4.never-default yes`: 이 연결이 default 경로를 만들지 않도록 고정
   - `connection.autoconnect-priority 10`: 재부팅 시 자동 생성 연결보다 `lab-net`을 우선
   - 시작 시 `nmcli connection delete lab-net || true`로 기존 연결을 지워 **재실행해도 결과가 같게(멱등성)** 함

## 7. 배운 점
- Vagrant box를 쓸 때는 먼저 **"이 OS는 네트워크를 무엇으로 관리하는가?"** 를 확인한다. (Ubuntu 서버: 넷플랜 / Kali·데스크톱: NetworkManager)
- AI에게 Vagrantfile을 요청할 때 **사용할 box 이름과 그 OS의 네트워크 관리 방식**까지 함께 알려준다.
- "카드는 켜져 있는데 IP가 없다"처럼 증상을 쪼개서 보면 원인 후보가 빠르게 줄어든다.
- 같은 개념도 도구마다 부르는 이름이 다르다. (`static` vs `manual`)

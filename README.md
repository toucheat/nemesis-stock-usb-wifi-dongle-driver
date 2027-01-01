# NEMESIS Stock USB Wi-Fi Dongle Driver

**v1.0.17 · toucheat · [GPL-2.0-only](LICENSE)**

Wi-Fi 모듈이 내장되지 않은 Gen5W 차량을 위한 USB Wi-Fi 동글 드라이버입니다. 지원되는 동글을 연결하고 xwtk의 [Enable Wireless Features](https://github.com/xwtk/wireless.projection)와 [Wireless CarPlay and Improved Android Auto](https://github.com/xwtk/projection.carplay-aa)를 함께 설치해 사용하세요.

> **[최신 USB 설치 파일 다운로드](https://github.com/toucheat/nemesis-stock-usb-wifi-dongle-driver/releases/latest)** · 릴리스의 Assets에서 `-USB.zip`으로 끝나는 파일을 받으세요. GitHub의 Download ZIP은 소스 코드입니다.

## 호환 환경

- Wi-Fi 모듈이 내장되지 않은 Gen5W 차량
- **지원 동글 예시** · ipTIME AX900mini (RTL8831BU), A3000mini (RTL8812BU) 등
- 패키지 ID `toucheat.wifi.dongle.driver`

| Realtek 칩셋 | TCC803x | TCC897x |
| --- | --- | --- |
| RTL8812BU / RTL8822BU | 지원 | 지원 |
| **RTL8812AU** (`8812au`) | **지원** | **미지원** |
| RTL8831BU / RTL8851BU | 지원 | 지원 |

**RTL8812AU는 TCC803x 전용**입니다. A3000mini에 쓰이는 RTL8812BU는 두 플랫폼 모두 지원합니다.

TCC897x는 1.0.17에서 전용 모듈을 추가했으며 실차 검증 전입니다. 지역 제한은 없으며, 기기의 커널 구성과 동글 USB ID에 따라 작동 여부가 달라질 수 있습니다.

**펌웨어별 설정** · `8851bu`는 펌웨어 지역이 `KOR`이면 국가 코드를 `KR`로 지정합니다. 그 외 지역이나 지역을 확인할 수 없는 경우에는 드라이버 기본값을 사용합니다. 설정은 내비 재부팅 후 모듈이 로드될 때 적용됩니다.

## 1.0.10 이후 변경 사항

- **1.0.17** · TCC897x에서는 Korea Projection 1.8.2의 `8851bu` 또는 `88x2bu` 원본 모듈을 자동 선택합니다. TCC803x는 1.0.15의 드라이버와 동작을 유지합니다.
- **1.0.15** · 설치 및 부팅 시 `ro.board.platform` 값이 `tcc803x`와 다르거나 비어 있어도 호환되는 기기에서 드라이버를 사용할 수 있도록 변경했습니다. Launch 진단에 커널 아키텍처를 추가했습니다.
- **1.0.14** · 동글 초기화 시 드라이버 상태 설정에 실패하면 1초 간격으로 최대 두 번 더 시도합니다. 정상 설정 시 추가 대기가 없습니다. 동글을 기다리는 동안 불필요한 프로세스 조회를 생략하고, 핫스팟 상태 확인과 로그 기록에 같은 분석 결과를 사용합니다.
- **1.0.13** · 드라이버 상태는 무선 인터페이스가 생성되거나 핫스팟을 시작할 때 확인합니다. TCP 연결, 라우팅, 방화벽, Wi-Fi 채널 등 상세 진단은 **Launch**를 선택할 때만 실행합니다.
- **1.0.12** · NEMESIS 패키지 목록에 USB Wi-Fi 동글 아이콘을 추가했습니다.
- **1.0.11** · 부팅 시 Android Auto 연결 보조 요청과 휴대폰 블루투스 주소 저장을 제거했습니다. 핫스팟은 기존처럼 자동으로 시작하며, 휴대폰 연결은 차량과 폰 프로젝션 소프트웨어가 처리합니다.

USB 장치 변경 시와 60초마다 실행하는 AOA Guard 점검은 그대로 유지했습니다. 1.0.14는 개발 차량에서 무선 Android Auto 동작을 확인했습니다.

## 설치와 사용

1. 주차한 상태에서 진행하세요. 같은 패키지 ID는 업데이트할 수 있습니다. 다른 동글 드라이버를 사용 중이면 먼저 삭제하고 내비를 재부팅하세요.
2. FAT32 USB 최상위에 `NEMESIS-Stock-USB-WiFi-Dongle-Driver-1.0.17-USB.zip`을 풉니다. `NEMESIS.data`와 `packages/`가 바로 보여야 합니다. 안쪽 ZIP은 그대로 둡니다.
3. USB로 설치한 뒤 설치 USB를 동글로 교체하고 내비를 재부팅합니다. 필요하면 폰 프로젝션 메뉴에서 휴대폰을 등록합니다.
4. 삭제할 때는 NEMESIS에서 제거한 뒤 내비를 재부팅합니다.

**내비 재부팅 후에도 Android Auto 또는 CarPlay가 연결되지 않으면** 차량의 블루투스 기기 목록에서 휴대폰을 삭제하고, 휴대폰의 블루투스 설정에서도 차량을 삭제하세요. 그런 다음 차량의 폰 프로젝션 메뉴에서 휴대폰을 새로 등록하세요.

**사용 중 동글 분리** · 다시 꽂으면 핫스팟은 복구될 수 있습니다. 재삽입 시 AA 연결을 강제하지 않습니다. 연결이 돌아오지 않으면 주차 후 동글을 꽂은 상태에서 내비를 재부팅하세요.

## 진단과 개인정보

쓰기 가능한 USB를 꽂고 NEMESIS에서 **Launch**를 선택하면 `toucheat.wifi.dongle.driver-logs/` 아래 새 폴더에 `dongle.log`와 `wifi-now.txt`가 저장됩니다. 기존 파일은 유지됩니다. USB 포트가 하나라면 재부팅 없이 동글을 저장 장치로 교체하세요.

동글을 분리하면 드라이버와 핫스팟의 이전 이벤트는 로그에서 볼 수 있지만, 분리 직전의 TCP 연결 상태와 Wi-Fi 채널은 기록되지 않습니다. 실시간 무선 정보는 동글을 연결한 상태에서 Launch로 확인하세요. 진단 자료는 공개 전 직접 확인하세요.

## 빌드

Python 3.9 이상에서 외부 Python 패키지 없이 빌드합니다. [BlackR 0.1.14 릴리스](https://github.com/neev-c5g/usb-wifi-dongle-for-5w/releases/tag/v0.1.14)에서 내부 패키지 `blackr.wifi.dongle-0.1.14.zip`을 준비합니다. [Korea Projection 1.8.2](https://github.com/StopDragon/korea-projection/releases/tag/v1.8.2)의 `korea-projection-1.8.2-usb.zip`은 압축을 풀지 않고 두 번째 인수로 지정하세요.

```sh
python3 build.py /path/to/blackr.wifi.dongle-0.1.14.zip /path/to/korea-projection-1.8.2-usb.zip
```

`build.py`는 BlackR의 모듈 3개와 `cdout`, Korea Projection의 TCC897x 모듈 2개를 SHA-256 검증 후 그대로 가져옵니다. `package/`의 서비스, 설치 스크립트 및 아이콘과 함께 묶습니다. 커널 모듈 자체는 다시 컴파일하지 않습니다.

| 생성 경로 | 용도 |
| --- | --- |
| `dist/NEMESIS-Stock-USB-WiFi-Dongle-Driver-1.0.17-USB.zip` | USB 설치 |
| `dist/toucheat.wifi.dongle.driver-1.0.17.zip` | NEMESIS 내부 패키지 |

Linux에서 아래 모의 테스트로 부팅, 재삽입 처리, USB 로그 보존을 확인할 수 있습니다.

```sh
bash tests/target.sh
bash tests/service.sh
```

## 라이선스와 재배포

수정판은 [GNU GPL v2.0 only](LICENSE)로 배포합니다. 보증은 제공하지 않습니다. 이 저장소에는 외부 커널 모듈과 `cdout` 바이너리가 없습니다. 빌드한 설치본을 공개할 때는 이 버전의 소스와 사용한 모듈 및 `cdout`의 정확한 대응 소스, 패치, 빌드 스크립트를 같은 릴리스에서 함께 제공하세요. 출처와 변경 내역은 [NOTICE.md](NOTICE.md)에 정리했습니다.

## 원본 프로젝트와 기여자

- **BlackR · neev-c5g** — [USB Wi-Fi 동글 드라이버 for 5W v0.1.14](https://github.com/neev-c5g/usb-wifi-dongle-for-5w/tree/v0.1.14). 동글 감지, USB 보호 처리, 모듈 로딩, `cdout` 및 Gen5W용 빌드의 기반입니다.
- **StopDragon** — [Korea Projection 1.8.2](https://github.com/StopDragon/korea-projection/releases/tag/v1.8.2)의 [TCC897x 모듈 및 대응 소스](https://github.com/StopDragon/korea-projection/tree/v1.8.2/third-party). 별도 앱과 서비스는 포함하지 않습니다.
- **Realtek Semiconductor Corp.** — 무선랜 드라이버 원저작자. 아래 링크는 BlackR에서 사용한 소스 버전입니다.
  - [cilynx/rtl88x2bu](https://github.com/cilynx/rtl88x2bu/tree/fc158d1f71b9e5dfcd1fccaf4d28725b65086e3b)
  - [morrownr/8812au-20210820](https://github.com/morrownr/8812au-20210820/tree/4722250273e4316daf9d8688e9916ea94c36a5ff)
  - [fofajardo/rtl8851bu](https://github.com/fofajardo/rtl8851bu/tree/9e37e7a1101316a05d5daede91549ea779b64539)
- **xwtk** — NEMESIS 및 무선 폰 프로젝션 연동 환경을 제공합니다.
- **toucheat** — 순정 핫스팟 연동, 핫스팟 복구 및 상태 확인, USB 진단 내보내기 및 배포용 패키징을 담당했습니다.

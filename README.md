# NEMESIS Stock USB Wi-Fi Dongle Driver

**v1.0.10 · toucheat · [GPL-2.0-only](LICENSE)**

Wi-Fi 모듈이 내장되지 않은 Gen5W 차량을 위한 USB Wi-Fi 동글 드라이버입니다. 지원되는 동글을 연결하고 xwtk의 [Enable Wireless Features](https://github.com/xwtk/wireless.projection)와 [Wireless CarPlay and Improved Android Auto](https://github.com/xwtk/projection.carplay-aa)를 함께 설치해 사용하세요.

> **[최신 USB 설치 파일 다운로드](https://github.com/toucheat/nemesis-stock-usb-wifi-dongle-driver/releases/latest)** · 릴리스의 Assets에서 `-USB.zip`으로 끝나는 파일을 받으세요. GitHub의 Download ZIP은 소스 코드입니다.

## 호환 환경

- Wi-Fi 모듈이 내장되지 않은 Gen5W 차량
- **지원 동글 예시** · ipTIME AX900mini (RTL8831BU), A3000mini (RTL8812BU) 등
- 패키지 ID `toucheat.wifi.dongle.driver`

| Realtek 칩셋 | 모듈 |
| --- | --- |
| RTL8812BU / RTL8822BU | `88x2bu.ko` |
| RTL8812AU | `8812au.ko` |
| RTL8831BU / RTL8851BU | `8851bu.ko` |

지역에 관계없이 설치를 시도할 수 있습니다. 기기와 동글에 따라 호환성이 달라지며, 해외 사양은 아직 실차 검증 전입니다. 1.0.8에서 무선 Android Auto 시작을 확인한 조합은 `0bda:b831`과 `8851bu`입니다. 다른 칩셋과 CarPlay는 별도 검증이 필요합니다.

**1.0.10 변경 사항** · `8851bu`는 펌웨어 지역이 `KOR`이면 국가 코드를 `KR`로 지정합니다. 그 외 지역이나 지역을 확인할 수 없는 경우에는 드라이버 기본값을 사용합니다. 설정은 내비 재부팅 후 모듈이 로드될 때 적용됩니다.

## 설치와 사용

1. 주차한 상태에서 진행하세요. 같은 패키지 ID는 업데이트할 수 있습니다. 다른 동글 드라이버를 사용 중이면 먼저 삭제하고 내비를 재부팅하세요.
2. FAT32 USB 최상위에 `NEMESIS-Stock-USB-WiFi-Dongle-Driver-1.0.10-USB.zip`을 풉니다. `NEMESIS.data`와 `packages/`가 바로 보여야 합니다. 안쪽 ZIP은 그대로 둡니다.
3. USB로 설치한 뒤 설치 USB를 동글로 교체하고 내비를 재부팅합니다. 필요하면 폰 프로젝션 메뉴에서 휴대폰을 등록합니다.
4. 삭제할 때는 NEMESIS에서 제거한 뒤 내비를 재부팅합니다.

**내비 재부팅 후에도 Android Auto 또는 CarPlay가 연결되지 않으면** 차량의 블루투스 기기 목록에서 휴대폰을 삭제하고, 휴대폰의 블루투스 설정에서도 차량을 삭제하세요. 그런 다음 차량의 폰 프로젝션 메뉴에서 휴대폰을 새로 등록하세요.

**시작 동작** · 정상 자동 연결은 바로 진행됩니다. 이전에 연결이 확인된 폰이 있으면 부팅 후 첫 동글에 한해 핫스팟 준비 9초 뒤부터 90초 이내에 최대 3회 보조 요청을 보냅니다. 이 시간은 탑승 제한 시간이 아닙니다.

**사용 중 동글 분리** · 다시 꽂으면 핫스팟은 복구될 수 있습니다. 재삽입 시 AA 연결을 강제하지 않습니다. 연결이 돌아오지 않으면 주차 후 동글을 꽂은 상태에서 내비를 재부팅하세요.

## 진단과 개인정보

쓰기 가능한 USB를 꽂고 NEMESIS에서 **Launch**를 선택하면 `toucheat.wifi.dongle.driver-logs/` 아래 새 폴더에 `dongle.log`와 `wifi-now.txt`가 저장됩니다. 기존 파일은 유지됩니다. USB 포트가 하나라면 재부팅 없이 동글을 저장 장치로 교체하세요.

마지막 AA 연결 폰의 Bluetooth 주소는 차량에 접근 권한이 제한된 파일로 저장되며 로그 내보내기에서 제외됩니다. 패키지 삭제 또는 교체 시 지워집니다. 진단 자료는 공개 전 직접 확인하세요.

## 빌드

Python 3.9 이상에서 외부 Python 패키지 없이 빌드합니다. [BlackR 0.1.14 릴리스](https://github.com/neev-c5g/usb-wifi-dongle-for-5w/releases/tag/v0.1.14)에서 내부 패키지 `blackr.wifi.dongle-0.1.14.zip`을 준비합니다. USB 설치본이라면 바깥 압축만 풀고 실제 내부 ZIP 경로를 인수로 지정하세요.

```sh
python3 build.py /path/to/blackr.wifi.dongle-0.1.14.zip
```

`build.py`는 원본 패키지에서 SHA-256이 일치하는 모듈 3개와 `cdout`만 가져옵니다. `tools/`의 Python 소스로 Android용 DEX 두 개를 생성하고 `package/`의 서비스 및 설치 스크립트와 함께 묶습니다. 커널 모듈 자체는 다시 컴파일하지 않습니다.

| 생성 경로 | 용도 |
| --- | --- |
| `dist/NEMESIS-Stock-USB-WiFi-Dongle-Driver-1.0.10-USB.zip` | USB 설치 |
| `dist/toucheat.wifi.dongle.driver-1.0.10.zip` | NEMESIS 내부 패키지 |

Linux에서 아래 모의 테스트로 부팅, 재삽입 처리, USB 로그 보존을 확인할 수 있습니다.

```sh
bash tests/service.sh
dash tests/startup.sh
```

## 라이선스와 재배포

수정판은 [GNU GPL v2.0 only](LICENSE)로 배포합니다. 보증은 제공하지 않습니다. 이 저장소에는 외부 커널 모듈과 `cdout` 바이너리가 없습니다. 빌드한 설치본을 공개할 때는 이 버전의 소스와 사용한 모듈 및 `cdout`의 정확한 대응 소스, 패치, 빌드 스크립트를 같은 릴리스에서 함께 제공하세요. 출처와 변경 내역은 [NOTICE.md](NOTICE.md)에 정리했습니다.

## 원본 프로젝트와 기여자

- **BlackR · neev-c5g** — [USB Wi-Fi 동글 드라이버 for 5W v0.1.14](https://github.com/neev-c5g/usb-wifi-dongle-for-5w/tree/v0.1.14). 동글 감지, USB 보호 처리, 모듈 로딩, `cdout` 및 Gen5W용 빌드의 기반입니다.
- **Realtek Semiconductor Corp.** — 무선랜 드라이버 원저작자. 아래 링크는 사용한 소스 버전입니다.
  - [cilynx/rtl88x2bu](https://github.com/cilynx/rtl88x2bu/tree/fc158d1f71b9e5dfcd1fccaf4d28725b65086e3b)
  - [morrownr/8812au-20210820](https://github.com/morrownr/8812au-20210820/tree/4722250273e4316daf9d8688e9916ea94c36a5ff)
  - [fofajardo/rtl8851bu](https://github.com/fofajardo/rtl8851bu/tree/9e37e7a1101316a05d5daede91549ea779b64539)
- **xwtk** — NEMESIS 및 무선 폰 프로젝션 연동 환경을 제공합니다.
- **toucheat** — 순정 핫스팟 연동, 부팅 시 AA 연결 보조, USB 진단 내보내기 및 배포용 패키징을 담당했습니다.

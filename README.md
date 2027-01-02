# USB Wi-Fi Dongle Driver

Wi-Fi가 내장되지 않은 현대·기아 Gen5W 차량에서 USB Wi-Fi 동글로 무선 Android Auto와 Apple CarPlay를 사용할 수 있도록 돕는 NEMESIS 드라이버입니다.

**[v1.1.4 USB 설치 파일 다운로드](https://github.com/toucheat/nemesis-stock-usb-wifi-dongle-driver/releases/download/v1.1.4/USB-WiFi-Dongle-Driver-1.1.4-USB.zip)** · [버전별 변경 내역](https://github.com/toucheat/nemesis-stock-usb-wifi-dongle-driver/releases)

**v1.1.4 실차 테스트** — TCC803x 차량에서 8851bu 동글로 재부팅 후 무선 Android Auto 연결에 성공했습니다. 핫스팟 시작 요청은 한 번만 실행됐습니다. 차량의 펌웨어와 동글의 USB ID에 따라 호환 여부가 달라질 수 있습니다.

## v1.1.4 주요 변경 사항

- USB와 `wlan0`의 상태 변화를 Netlink로 감지합니다. 정상 연결 후에는 주기적인 USB 검사와 핫스팟 확인을 멈춥니다.
- 부팅 시 드라이버 상태를 복구하고 핫스팟이 준비되지 않은 경우에만 시작을 다시 요청합니다.
- 동글을 다시 꽂아 새 `wlan0`에 IPv4 주소가 할당되면 CarPlay 재연결을 한 번 요청합니다. 차량에 따라 재연결되지 않을 수 있습니다. Android Auto에는 재연결 요청을 보내지 않습니다.
- **Launch**에서 현재 IPv4 주소를 확인하고 진단 로그에 저장할 수 있습니다.

## 설치 전 준비

- **차량** — Wi-Fi가 내장되지 않은 Gen5W 헤드유닛(TCC803x 또는 TCC897x)
- **준비물** — FAT32 형식의 설치용 USB 메모리와 지원되는 USB Wi-Fi 동글
- **함께 설치할 패키지** — xwtk의 [Enable Wireless Features](https://github.com/xwtk/wireless.projection)와 [Wireless CarPlay and Improved Android Auto](https://github.com/xwtk/projection.carplay-aa)

| 동글 예시 | Realtek 칩셋 | TCC803x | TCC897x |
| --- | --- | :---: | :---: |
| ipTIME AX900mini (RTL8831BU) | RTL8831BU / RTL8851BU | 지원 | 지원 |
| ipTIME A3000mini (RTL8812BU) | RTL8812BU / RTL8822BU | 지원 | 지원 |
| — | **RTL8812AU** | 지원 | **미지원** |

## 설치 및 업데이트

주차한 상태에서 진행하세요. 기존 버전은 바로 업데이트할 수 있습니다. 다른 USB Wi-Fi 드라이버를 사용 중이라면 먼저 제거하고 내비게이션을 재부팅하세요.

1. 위에서 받은 `-USB.zip` 파일을 FAT32 USB 메모리의 최상위 폴더에 풉니다.
2. USB를 열었을 때 `NEMESIS.data`와 `packages` 폴더가 바로 보이는지 확인합니다. **`packages` 안의 ZIP은 풀지 마세요.**
3. 차량에 USB 메모리를 꽂고 NEMESIS에서 설치하거나 업데이트합니다.
4. 설치가 끝나면 USB 메모리를 빼고 **Wi-Fi 동글을 꽂은 상태로 내비게이션을 재부팅**합니다.
5. 처음 연결하는 휴대폰은 차량의 **폰 프로젝션** 메뉴에서 등록합니다.

삭제할 때는 NEMESIS에서 드라이버를 제거한 뒤 내비게이션을 재부팅하세요.

## 연결이 안 될 때

| 증상 | 확인할 내용 |
| --- | --- |
| 재부팅 후에도 Android Auto 또는 CarPlay가 연결되지 않음 | 차량의 블루투스 목록에서 휴대폰을 삭제하고, 휴대폰에서도 차량을 삭제하세요. 차량의 **폰 프로젝션** 메뉴에서 다시 등록하세요. |
| 동글을 뺐다가 다시 꽂은 뒤 연결되지 않음 | 주차 후 동글을 꽂은 상태에서 내비게이션을 재부팅하세요. |
| 핫스팟이 보이지 않음 | NEMESIS에서 이 드라이버의 **Launch**를 눌러 상태를 확인하세요. 플랫폼을 식별하지 못하거나 지원하지 않으면 드라이버 로드를 중단하고 사유를 표시합니다. |

<details>
<summary>USB에 진단 로그 저장하기</summary>

쓰기 가능한 USB 메모리를 꽂고 **Launch**를 누르면 `toucheat.wifi.dongle.driver-logs/` 아래 새 폴더에 `dongle.log`와 `wifi-now.txt`가 저장됩니다. 기존 파일은 유지됩니다.

USB 포트가 하나라면 재부팅하지 않고 동글을 USB 메모리로 교체하세요. 드라이버와 핫스팟의 이전 기록은 남지만 실시간 연결 상태와 Wi-Fi 채널은 동글이 연결된 상태에서만 확인할 수 있습니다. 로그를 공개하기 전에는 내용을 확인하세요.

</details>

<details>
<summary>개발자용 · 호환 조건, 빌드 및 테스트</summary>

- 패키지 ID는 `toucheat.wifi.dongle.driver`입니다.
- `3.18.24-tcc` 32비트 ARM 커널에서 `ro.board.platform`이 `tcc803x` 또는 `tcc897x`일 때만 드라이버를 로드합니다.
- 지역 제한은 없습니다. `8851bu`는 국내 펌웨어(`KOR`)에서만 국가 코드를 `KR`로 지정합니다. 그 외에는 드라이버 기본값을 사용합니다.

Android 부팅 완료 후 Netlink 소켓을 엽니다. 감시 오류가 발생하면 최대 3회 재시도하고, 계속 실패하면 5초 주기로 상태를 확인합니다.

패키지에 포함된 ARM 실행 파일을 그대로 사용해 빌드할 수 있습니다. 직접 컴파일하려면 Zig 0.13.0으로 아래 명령을 실행하세요.

```sh
zig cc -target arm-linux-musleabi -mcpu=baseline -Os -static -s package/src/watch.c -o package/bin/usb-events
```

Python 3.9 이상에서 [BlackR 0.1.14](https://github.com/neev-c5g/usb-wifi-dongle-for-5w/releases/tag/v0.1.14)의 내부 패키지와 [Korea Projection 1.8.2](https://github.com/StopDragon/korea-projection/releases/tag/v1.8.2)의 USB 설치 ZIP을 사용합니다.

```sh
python3 build.py /path/to/blackr.wifi.dongle-0.1.14.zip /path/to/korea-projection-1.8.2-usb.zip
```

빌드 시 원본 모듈과 `cdout`의 SHA-256을 확인합니다. USB 설치본과 NEMESIS 내부 패키지는 `dist/`에 생성됩니다. Linux에서 다음 명령으로 모의 테스트를 실행할 수 있습니다.

```sh
bash tests/target.sh
bash tests/service.sh
```

</details>

## 원본 프로젝트와 기여자

- **StopDragon · [Korea Projection 1.8.2](https://github.com/StopDragon/korea-projection/tree/v1.8.2/third-party)** — TCC803x와 TCC897x용 `8851bu`, `88x2bu` 모듈을 제공합니다. 각 플랫폼의 원본 바이너리를 그대로 사용합니다.
- **neev-c5g · [BlackR 0.1.14](https://github.com/neev-c5g/usb-wifi-dongle-for-5w/tree/v0.1.14)** — 동글 감지, USB 보호 및 모듈 로딩의 기반입니다. TCC803x용 `8812au`와 `cdout`을 사용합니다.
- **Realtek Semiconductor Corp.** — USB 무선랜 드라이버 원저작자입니다.
- **xwtk** — NEMESIS와 무선 폰 프로젝션 패키지를 제공합니다.
- **toucheat** — 플랫폼별 드라이버 선택, 순정 핫스팟 연동과 복구, USB 로그 내보내기 및 패키지 배포를 담당합니다.

## 라이선스

[GPL-2.0-only](LICENSE) · [출처 및 변경 내역](NOTICE.md)

보증은 제공하지 않습니다. 설치본을 재배포할 때는 패키지 소스와 사용한 커널 모듈 및 `cdout`의 대응 소스, 패치, 빌드 스크립트를 함께 제공하세요.

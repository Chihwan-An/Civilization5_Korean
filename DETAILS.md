# 문명 5 (Steam macOS) 한글 패치: 자세한 설명

Steam용 **Civilization V**(macOS, 64비트 Aspyr 빌드)를 한글로 플레이하기 위한 설치 스크립트입니다.

- 번역: Steam **공식 한국어 번역**(Windows용 언어 데이터)을 본인 계정으로 직접 받아 사용
- 폰트: [youknowone/macciv5-ko](https://github.com/youknowone/macciv5-ko)의 한글 비트맵 폰트 (이 저장소 `font/`에 출처와 함께 포함)
- 원본 백업, 미리보기(dry-run), 설치 검증, **원상 복구** 지원

## 테스트 환경 / 상태

| 항목 | 내용 |
|---|---|
| 확인한 기기 | MacBook Pro (Apple M1 Pro) |
| 게임 버전 | Civilization V 1.4.2 (build 180925), Steam |
| 메뉴·게임 내 한글 표시 | ✅ 동작 확인 (게임 캐시에 한국어 12,404키 로딩 확인) |
| DLC·확장팩 텍스트 | ⚠️ 스크립트는 지원, 실제 로딩은 미검증 ([아래](#dlc확장팩-한글화) 참고) |
| 한글 패치 상태의 멀티플레이 | ⚠️ 아직 검증 전 ([아래](#멀티플레이) 참고) |

## 설치 방법 (약 5분)

### 0. 준비
- Steam에서 Civilization V 설치 후 **한 번 실행했다가 종료**합니다. 설정 파일을 만들기 위한 단계입니다.
- 멀티플레이를 할 경우, 모든 참가자의 **확장팩/DLC 구성이 같아야** 합니다.

### 1. Steam 공식 한국어 데이터 받기
터미널에서 Steam 콘솔을 엽니다.
```bash
open steam://open/console
```
Steam 콘솔 입력창에 아래를 입력하고 `Depot download complete`가 나올 때까지 기다립니다(약 113MB).
```
download_depot 8930 16881
```

### 2. 이 저장소 받기 (설치 스크립트 + 한글 폰트 포함)
```bash
cd ~
git clone https://github.com/Chihwan-An/Civilization5_Korean.git
cd Civilization5_Korean
```
git이 없다면 GitHub 페이지에서 **Code → Download ZIP**으로 받아 압축을 풀고, 터미널에서 그 폴더로 이동해도 됩니다.

### 3. 설치 (게임을 완전히 끈 상태에서)
```bash
chmod +x civ5-ko.sh
./civ5-ko.sh check              # 경로/버전/파일 확인 (아무것도 바꾸지 않음)
./civ5-ko.sh install --dry-run  # 바꿀 파일 목록 미리보기
./civ5-ko.sh install            # 실제 설치
```
마지막에 `verify OK`가 나오면 성공입니다. Steam에서 게임을 실행하면 한글로 나옵니다.

## DLC·확장팩 한글화

본편 한국어 depot(16881)에는 **DLC 번역이 없습니다** (`Assets/Gameplay/XML/NewText`만 있음).
DLC 번역은 DLC별 Windows depot 안의 `Assets/DLC/<폴더>/Gameplay/XML/Text/KO_KR/`에 있다고 알려져 있습니다.
`civ5-ko.sh`는 받아 둔 depot을 모두 뒤져서 이 폴더를 찾아 설치합니다.

### 동작 방식
- Mac판도 DLC 패키지(`.Civ5Pkg`)에 적힌 텍스트 파일 이름을 `Text/` 아래 **모든 언어 폴더**에서 읽습니다.
  (게임 캐시 `Localization-Mongolia.db`의 `ScannedFiles`에서 `DE_DE`, `en_US`, `FR_FR`… 폴더를 모두 읽는 것을 확인)
- 그래서 `KO_KR/` 폴더를 **추가**만 하고, `.Civ5Pkg`나 게임 데이터는 건드리지 않습니다.
- 영어(`en_US`) 파일과 이름·하위 경로가 같은 한국어 XML만 넣고, 나머지는 `제외`로 출력합니다.
- 게임에 설치되지 않은 DLC는 건너뜁니다. 텍스트 XML 외의 파일(Lua, GameData, 실행 파일)은 복사하지 않습니다.

### 받는 방법
DLC를 **소유한 계정에서만** 받을 수 있습니다. Steam 콘솔(`open steam://open/console`)에서:
```
download_depot 8930 <Windows Depot ID>
```
그다음 `./civ5-ko.sh reinstall` → `./civ5-ko.sh report`.

아래 ID와 폴더 대응은 SteamDB 목록 기준이며 **직접 확인한 것은 없습니다.** 받은 뒤 `check`가 출력하는 폴더 이름이 기준입니다.

| 콘텐츠 | Windows Depot | 게임 폴더(추정) |
|---|---|---|
| 신과 왕 | 16870 | `Expansion` |
| 멋진 신세계 | 235580 | `Expansion2` |
| 몽골 | 16865 | `DLC_01` |
| 스페인·잉카 | 16867 | `DLC_02` |
| 바빌론 | 16868 | `DLC_Deluxe` |
| 폴리네시아 | 99610 | `DLC_03` |
| 덴마크 | 99611 | `DLC_04` |
| 한국 | 99612 | `DLC_05` |
| 고대 불가사의 | 99613 | `DLC_06` |
| 신대륙 정복 디럭스 | 266720 | `DLC_07` |
| 지도 팩 (Cradle of Civilization 4종, Multiplayer, Changing Worlds 2종) | 16860–16863, 16866, 235584, 235585 | 미확인 |

- `Shared` 폴더(자연경관·지도 팩 텍스트, 132키)의 한국어 출처는 아직 찾지 못했습니다.
- 다른 한국어 소스(같은 `Assets/DLC/...` 구조의 폴더)를 쓰려면: `CIV5KO_EXTRA_SRC="/경로" ./civ5-ko.sh reinstall`
- 네이버 카페 커뮤니티 패치(2016/2023/2026)는 로그인해야 받을 수 있어 분석하지 못했습니다.

### 적용 상태 확인
```bash
./civ5-ko.sh report
```
본편과 설치된 DLC마다 영어 키 수, 대응 키, 누락, 커버리지, XML 오류, 그리고 **게임 캐시(`Localization-*.db`)에 한국어가 실제로 로딩됐는지**를 표로 보여 줍니다.
설치 후 게임을 한 번 실행해야 `실제 게임 로딩` 칸이 채워집니다.

## 되돌리기 / 재설치
```bash
./civ5-ko.sh restore   # 원상 복구 (영어로 돌아감)
./civ5-ko.sh verify    # 설치 상태 확인
./civ5-ko.sh reinstall # 복구 후 다시 설치 (DLC depot을 새로 받았을 때)
```
Steam 업데이트나 "게임 파일 무결성 확인"을 하면 패치가 풀릴 수 있습니다. 이때 `verify`가 실패하면 `restore` 후 `install`을 다시 실행하세요.

## 문제 해결

| 증상 | 조치 |
|---|---|
| `검증된 빌드와 다릅니다` | 게임이 업데이트된 경우입니다. 확인 후 `./civ5-ko.sh install --force` |
| `한국어 depot 없음` | 1단계 `download_depot`을 다시 실행 |
| `한글 폰트 없음` | 저장소의 `font/` 폴더가 `civ5-ko.sh`와 같은 위치에 있는지 확인 |
| `config.ini 없음` | 게임을 한 번 켰다 끈 뒤 다시 설치 |
| `이미 설치됨` | `./civ5-ko.sh reinstall` |
| 글자 깨짐 / 네모 표시 | `./civ5-ko.sh verify` 결과와 스크린샷을 Issue로 올려 주세요 |

## 무엇이 바뀌나요?

경로 기준: `~/Library/Application Support/Steam/steamapps/common/Sid Meier's Civilization V/Civilization V.app/Contents/`

| 위치 | 변경 |
|---|---|
| `Assets/Assets/Gameplay/XML/NewText/` | `Korean.xml`, `KO_KR/` 번역 44개, 크레딧 파일 **추가**. `Korean.xml`에서는 Windows 전용 폰트 지정(`UseExtendedFont`, `FontName`)만 제거 |
| `Assets/Assets/DLC/<폴더>/Gameplay/XML/Text/KO_KR/` | 받아 둔 DLC 한국어 XML **추가** (해당 DLC가 설치된 경우만) |
| `Assets/Assets/UI/Fonts/Tw Cent MT/` | `TwCenMT14~24.ggxml` 6개 **교체**(원본 백업), `KoTwCenMT*.dds` 12개 **추가** |
| `~/Library/Application Support/Sid Meier's Civilization 5/config.ini` | `Language = ko_KR` 한 줄만 변경 |

- `English.xml`은 수정하지 않습니다. 번역이 없는 문장은 빈칸 대신 영어로 표시됩니다.
- 백업과 변경 파일 목록(SHA-256)은 `~/Library/Application Support/civ5-ko-backup/`에 저장됩니다.

### 기술 메모: 왜 `KoTwCenMT*.dds`인가
macOS 64비트 빌드는 원본 폰트 텍스처(`twcenmt16.dds` 등)를 `Assets/Resource/DX9/UITextures.fpk` 안에 갖고 있습니다.
한글 DDS를 같은 이름으로 넣으면 fpk 안의 원본이 먼저 로드됩니다. 그러면 한글 글자표(ggxml)가 영어 텍스처를 가리키게 되어 **글자가 깨집니다**.
그래서 한글 텍스처는 `Ko` 접두사를 붙인 고유 이름으로 넣고, ggxml이 그 이름을 가리키도록 바꿨습니다.
게임 UI가 쓰는 `Base/Soft/Stroke` 글꼴 스타일도 한글 텍스처에 연결했습니다.

## 멀티플레이

- 이 패치는 텍스트(언어 테이블)와 폰트만 바꿉니다. 게임 규칙 데이터나 모드는 건드리지 않습니다.
- 그래서 멀티플레이에 영향이 없을 것으로 예상하지만, **아직 직접 검증하지는 않았습니다.**
- 2019년 64비트 업데이트 이후 Mac ↔ Windows 크로스플레이는 되지 않습니다. 맥끼리만 플레이하세요.

- 참가자끼리 패치 구성이 같은지는 `./civ5-ko.sh fingerprint`로 비교합니다. 출력되는 16자리 값이 같으면 설치된 파일과 내용이 같습니다.
  (DLC 구성이 다르면 값도 다릅니다. 파일 목록은 `~/Library/Application Support/civ5-ko-backup/fingerprint.txt`)

권장 확인 순서는 아래와 같습니다. 결과를 Issue로 공유해 주시면 반영하겠습니다.
1. 패치 없이 맥끼리 접속되는지 확인
2. 한 명만 패치한 상태로 접속
3. 전원 패치 후 접속, 20턴 이상 진행
4. 저장 → 종료 → 불러오기·재접속

## 출처 / 라이선스
| 파일 | 출처 | 이 저장소 포함 여부 |
|---|---|---|
| `font/` 한글 비트맵 폰트 (DDS 12개, ggxml 6개) | [youknowone/macciv5-ko](https://github.com/youknowone/macciv5-ko) `font/` (2011-09-14), 원본 그대로 | 포함 ([font/SOURCE.md](font/SOURCE.md)) |
| 한국어 번역 XML (`Korean.xml`, `KO_KR/` 44개, DLC `KO_KR/`) | Firaxis/2K 공식 Civilization V 한국어 데이터, Steam depot 16881 및 DLC별 depot | **미포함**: 게임사 저작물이라 재배포하지 않습니다. 1단계 `download_depot`으로 각자 계정에서 받습니다 |
- 설치 스크립트(`civ5-ko.sh`)는 자유롭게 수정·공유해도 됩니다.

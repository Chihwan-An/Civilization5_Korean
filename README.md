# 문명 5 (Steam macOS) 한글 패치: Apple Silicon 맥용

Steam용 **Civilization V**(macOS, 64비트 Aspyr 빌드)를 한글로 플레이하기 위한 설치 스크립트입니다.

- 번역: Steam **공식 한국어 번역**(Windows용 언어 데이터)을 본인 계정으로 직접 받아 사용
- 폰트: [youknowone/macciv5-ko](https://github.com/youknowone/macciv5-ko)의 한글 비트맵 폰트 (이 저장소 `font/`에 출처와 함께 포함)
- 원본 백업, 미리보기(dry-run), 설치 검증, **원상 복구** 지원

## 테스트 환경 / 상태

| 항목 | 내용 |
|---|---|
| 확인한 기기 | MacBook Pro (Apple M1 Pro) |
| 게임 버전 | Civilization V 1.4.2 (build 180925), Steam |
| 메뉴·게임 내 한글 표시 | ✅ 동작 확인 |
| G&K / BNW 확장팩 텍스트 | ⚠️ 미번역 (영어로 표시) |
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

## 되돌리기 / 재설치
```bash
./civ5-ko.sh restore   # 원상 복구 (영어로 돌아감)
./civ5-ko.sh verify    # 설치 상태 확인
```
Steam 업데이트나 "게임 파일 무결성 확인"을 하면 패치가 풀릴 수 있습니다. 이때 `verify`가 실패하면 `restore` 후 `install`을 다시 실행하세요.

## 문제 해결

| 증상 | 조치 |
|---|---|
| `검증된 빌드와 다릅니다` | 게임이 업데이트된 경우입니다. 확인 후 `./civ5-ko.sh install --force` |
| `한국어 depot 없음` | 1단계 `download_depot`을 다시 실행 |
| `한글 폰트 없음` | 저장소의 `font/` 폴더가 `civ5-ko.sh`와 같은 위치에 있는지 확인 |
| `config.ini 없음` | 게임을 한 번 켰다 끈 뒤 다시 설치 |
| `이미 설치됨` | `restore` 후 `install` |
| 글자 깨짐 / 네모 표시 | `./civ5-ko.sh verify` 결과와 스크린샷을 Issue로 올려 주세요 |

## 무엇이 바뀌나요?

경로 기준: `~/Library/Application Support/Steam/steamapps/common/Sid Meier's Civilization V/Civilization V.app/Contents/`

| 위치 | 변경 |
|---|---|
| `Assets/Assets/Gameplay/XML/NewText/` | `Korean.xml`, `KO_KR/` 번역 44개, 크레딧 파일 **추가**. `Korean.xml`에서는 Windows 전용 폰트 지정(`UseExtendedFont`, `FontName`)만 제거 |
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

권장 확인 순서는 아래와 같습니다. 결과를 Issue로 공유해 주시면 반영하겠습니다.
1. 패치 없이 맥끼리 접속되는지 확인
2. 한 명만 패치한 상태로 접속
3. 전원 패치 후 접속, 20턴 이상 진행
4. 저장 → 종료 → 불러오기·재접속

## 출처 / 라이선스
| 파일 | 출처 | 이 저장소 포함 여부 |
|---|---|---|
| `font/` 한글 비트맵 폰트 (DDS 12개, ggxml 6개) | [youknowone/macciv5-ko](https://github.com/youknowone/macciv5-ko) `font/` (2011-09-14), 원본 그대로 | 포함 ([font/SOURCE.md](font/SOURCE.md)) |
| 한국어 번역 XML (`Korean.xml`, `KO_KR/` 44개) | Firaxis/2K 공식 Civilization V 한국어 데이터, Steam depot 16881 | **미포함**: 게임사 저작물이라 재배포하지 않습니다. 1단계 `download_depot`으로 각자 계정에서 받습니다 |
- 설치 스크립트(`civ5-ko.sh`)는 자유롭게 수정·공유해도 됩니다.

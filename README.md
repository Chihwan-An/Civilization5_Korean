# 문명 5 (Steam macOS) 한글 패치

Apple Silicon 맥 / Steam판 Civilization V를 한글로 바꿉니다. (M1 Pro, 게임 빌드 180925에서 확인)

## 설치

1. 게임을 한 번 켰다가 끕니다.
2. 터미널에서 `open steam://open/console` → Steam 콘솔에 입력:
   ```
   download_depot 8930 16881
   ```
   `Depot download complete`가 나올 때까지 기다립니다.
3. 터미널에서:
   ```bash
   git clone https://github.com/Chihwan-An/Civilization5_Korean.git
   cd Civilization5_Korean
   ./civ5-ko.sh install
   ```
   `verify OK`가 나오면 완료입니다.

되돌리기: `./civ5-ko.sh restore`

DLC·확장팩 번역: 해당 DLC의 Windows depot을 받은 뒤 `./civ5-ko.sh reinstall`, 적용 확인은 `./civ5-ko.sh report` ([DETAILS.md](DETAILS.md#dlc확장팩-한글화))

문제 해결, 바뀌는 파일, 멀티플레이 관련 내용은 [DETAILS.md](DETAILS.md)를 참고하세요.

## 출처
- 한국어 번역: Firaxis/2K 공식 데이터 (Steam depot 16881). 저장소에 포함하지 않으며, 2단계에서 각자 받습니다.
- 한글 폰트 `font/`: [youknowone/macciv5-ko](https://github.com/youknowone/macciv5-ko) ([font/SOURCE.md](font/SOURCE.md))

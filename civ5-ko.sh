#!/bin/bash
# Civilization V (Steam macOS, 64-bit Aspyr build) 한글 패치 설치/검증/복구
# 사용법:
#   ./civ5-ko.sh check              # 경로·버전·패치 파일 확인 (변경 없음)
#   ./civ5-ko.sh install --dry-run  # 무엇을 바꿀지 출력만
#   ./civ5-ko.sh install            # 설치 (백업 + manifest 기록)
#   ./civ5-ko.sh verify             # manifest 기준 설치 상태 확인
#   ./civ5-ko.sh restore            # 백업으로 원상 복구
#   ./civ5-ko.sh reinstall          # restore 후 install (DLC depot을 새로 받았을 때)
#   ./civ5-ko.sh report             # 본편/DLC별 번역 커버리지와 게임 로딩 여부 표 (python3 필요)
#   ./civ5-ko.sh fingerprint        # 멀티플레이 참가자끼리 비교할 패치 구성 해시
# 번역: Steam 공식 Windows 한국어 depot (download_depot 8930 16881)
#       DLC: 받아 둔 depot 중 Assets/DLC/<폴더>/Gameplay/XML/Text/KO_KR 가 있는 것 (DETAILS.md 참고)
#       CIV5KO_EXTRA_SRC="경로1:경로2" 로 다른 폴더(같은 구조)를 추가 소스로 지정 가능
# 폰트: github.com/youknowone/macciv5-ko 의 한글 DDS 비트맵 폰트 (이 스크립트 옆 macciv5-ko/font 또는 font/)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
FONT_SRC="$SCRIPT_DIR/font"
[ -d "$FONT_SRC" ] || FONT_SRC="$SCRIPT_DIR/macciv5-ko/font"
[ -d "$FONT_SRC" ] || { echo "ERROR: 한글 폰트 없음. 이 폴더에서 실행: git clone https://github.com/youknowone/macciv5-ko" >&2; exit 1; }
TESTED_BUNDLE_VERSION="180925"
STATE_DIR="$HOME/Library/Application Support/civ5-ko-backup"
MANIFEST="$STATE_DIR/manifest.tsv"
CONFIG_DIR="$HOME/Library/Application Support/Sid Meier's Civilization 5"
CONFIG_INI="$CONFIG_DIR/config.ini"

CMD="${1:-}"; shift || true
DRY=0; FORCE=0
for a in "$@"; do
  case "$a" in --dry-run) DRY=1;; --force) FORCE=1;; *) echo "unknown option: $a"; exit 2;; esac
done

log(){ printf '%s\n' "$*"; }
die(){ printf 'ERROR: %s\n' "$*" >&2; exit 1; }
sha(){ shasum -a 256 "$1" | awk '{print $1}'; }

# ---------- 경로 탐색 ----------
find_app() {
  local libs=() steam="$HOME/Library/Application Support/Steam"
  libs+=("$steam")
  if [ -f "$steam/steamapps/libraryfolders.vdf" ]; then
    while IFS= read -r p; do libs+=("$p"); done < <(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"/\1/p' "$steam/steamapps/libraryfolders.vdf")
  fi
  for l in "${libs[@]}"; do
    local a="$l/steamapps/common/Sid Meier's Civilization V/Civilization V.app"
    [ -d "$a/Contents/Assets/Assets" ] && { printf '%s' "$a"; return 0; }
  done
  return 1
}
find_depot() {
  local c
  for c in \
    "$HOME/Library/Application Support/Steam/Steam.AppBundle/Steam/Contents/MacOS/steamapps/content/app_8930/depot_16881" \
    "$HOME/Library/Application Support/Steam/steamapps/content/app_8930/depot_16881"; do
    [ -f "$c/Assets/Gameplay/XML/NewText/Korean.xml" ] && { printf '%s' "$c"; return 0; }
  done
  return 1
}
# 받아 둔 depot(+추가 소스)에서 DLC 한국어 폴더 찾기: "DLC폴더명<TAB>KO_KR경로" 출력
dlc_sources() {
  local roots=() r d
  for r in \
    "$HOME/Library/Application Support/Steam/Steam.AppBundle/Steam/Contents/MacOS/steamapps/content/app_8930" \
    "$HOME/Library/Application Support/Steam/steamapps/content/app_8930"; do
    [ -d "$r" ] && roots+=("$r")
  done
  if [ -n "${CIV5KO_EXTRA_SRC:-}" ]; then
    local IFS=':'; for r in $CIV5KO_EXTRA_SRC; do [ -d "$r" ] && roots+=("$r"); done
  fi
  [ ${#roots[@]} -gt 0 ] || return 0
  # 폴더명은 Assets/DLC/ 아래 상대 경로 (예: DLC_01, Expansion, Expansion/DLC/DLC_01 ← 신과 왕용 DLC 텍스트)
  find "${roots[@]}" -type d -ipath '*/Assets/DLC/*/Gameplay/XML/Text/KO_KR' 2>/dev/null | while IFS= read -r d; do
    local top="${d%/*/*/*/*}"
    printf '%s\t%s\n' "${top#*/[Aa]ssets/DLC/}" "$d"
  done
}

APP="$(find_app)" || die "Civilization V.app 을 찾지 못했습니다. Steam에서 설치했는지 확인하세요."
C="$APP/Contents"
A="$C/Assets/Assets"
NT="$A/Gameplay/XML/NewText"

check() {
  log "게임: $APP"
  local ver; ver=$(plutil -extract CFBundleVersion raw "$C/Info.plist" 2>/dev/null || echo "?")
  log "버전: $(plutil -extract CFBundleShortVersionString raw "$C/Info.plist" 2>/dev/null) (build $ver)"
  log "실행 파일: $(file -b "$C/MacOS/Civilization V" | cut -c1-40)"
  if [ "$ver" != "$TESTED_BUNDLE_VERSION" ] && [ $FORCE -ne 1 ]; then
    die "검증된 빌드($TESTED_BUNDLE_VERSION)와 다릅니다. 확인 후 --force 로 진행하세요."
  fi
  [ -f "$NT/English.xml" ] || die "구조가 다릅니다: $NT/English.xml 없음"
  [ -d "$A/UI/Fonts/Tw Cent MT" ] || die "구조가 다릅니다: UI/Fonts/Tw Cent MT 없음"
  [ -d "$C/AspyrAssets/global/Font" ] || die "구조가 다릅니다: AspyrAssets/global/Font 없음"
  DEPOT="$(find_depot)" || die "한국어 depot 없음. Steam 콘솔(steam://open/console)에서: download_depot 8930 16881"
  log "한국어 depot: $DEPOT"
  local n; n=$(find "$DEPOT/Assets/Gameplay/XML/NewText/KO_KR" -name '*.xml' | wc -l | tr -d ' ')
  [ "$n" -ge 40 ] || die "번역 파일이 부족합니다 ($n개)"
  local bad=0 f
  while IFS= read -r f; do xmllint --noout "$f" 2>/dev/null || { log "XML 오류: $f"; bad=1; }; done < <(find "$DEPOT/Assets/Gameplay/XML/NewText" -name '*.xml')
  [ $bad -eq 0 ] || die "번역 XML 문법 오류"
  local d; for s in 14 16 18 20 22 24; do
    for d in "TwCenMT$s.dds" "TwCenMT${s}Shadow.dds"; do [ -s "$FONT_SRC/resource/Common/$d" ] || die "폰트 누락: $d"; done
    [ -s "$FONT_SRC/assets/UI/Fonts/Tw Cent MT/TwCenMT$s.ggxml" ] || die "폰트 누락: TwCenMT$s.ggxml"
  done
  log "번역 XML ${n}개, 폰트 18개 확인 완료"
  local dn dsrc
  while IFS=$'\t' read -r dn dsrc; do
    if [ -d "$A/DLC/$dn" ]; then log "DLC 한국어 소스: $dn ($(find "$dsrc" -type f -iname '*.xml' | wc -l | tr -d ' ')개) ← $dsrc"
    else log "DLC 한국어 소스: $dn (게임에 이 DLC 미설치 → 설치 안 함)"; fi
  done < <(dlc_sources)
  [ -f "$CONFIG_INI" ] && log "config.ini Language: $(sed -n 's/^Language = //p' "$CONFIG_INI")" || log "config.ini 없음 (게임을 한 번 실행해야 생성됨)"
}

# ---------- 설치 ----------
BK=""
put() { # put SRC DST : 기존 파일은 백업 후 교체, 새 파일은 added 로 기록
  local src="$1" dst="$2" kind
  if [ -e "$dst" ]; then kind=modified; else kind=added; fi
  if [ $DRY -eq 1 ]; then log "[dry-run] $kind  ${dst#$C/}"; return; fi
  if [ "$kind" = modified ] && ! grep -qF "	$dst	" "$MANIFEST" 2>/dev/null; then
    mkdir -p "$BK/$(dirname "${dst#/}")"; cp -p "$dst" "$BK/${dst#/}"
  fi
  local orig="-"; [ "$kind" = modified ] && orig=$(sha "$dst")
  mkdir -p "$(dirname "$dst")"; cp "$src" "$dst"
  grep -qF "	$dst	" "$MANIFEST" 2>/dev/null || printf '%s\t%s\t%s\t%s\n' "$kind" "$dst" "$orig" "$(sha "$dst")" >> "$MANIFEST"
}

install() {
  check
  if [ -f "$MANIFEST" ] && [ $DRY -eq 0 ]; then die "이미 설치됨. DLC 번역을 새로 받았다면: ./civ5-ko.sh reinstall"; fi
  TMP=$(mktemp -d)
  trap 'rm -rf "$TMP"' EXIT
  if [ $DRY -eq 0 ]; then
    mkdir -p "$STATE_DIR"; BK="$STATE_DIR/files"; mkdir -p "$BK"
    printf 'kind\tpath\torig_sha256\tnew_sha256\n' > "$MANIFEST"
    printf 'build=%s\ndate=%s\napp=%s\n' "$(plutil -extract CFBundleVersion raw "$C/Info.plist")" "$(date '+%F %T')" "$APP" > "$STATE_DIR/info.txt"
  fi

  # 1) 번역 텍스트 (Windows 전용 폰트 지정 태그 제거)
  local S="$DEPOT/Assets/Gameplay/XML/NewText" f rel
  sed -e '/UseExtendedFont/d' -e '/FontName/d' "$S/Korean.xml" > "$TMP/Korean.xml"
  xmllint --noout "$TMP/Korean.xml"
  put "$TMP/Korean.xml" "$NT/Korean.xml"
  put "$S/CIV5Credits_ko_KR.txt" "$NT/CIV5Credits_ko_KR.txt"
  while IFS= read -r f; do rel="${f#$S/}"; put "$f" "$NT/$rel"; done < <(find "$S/KO_KR" -type f)

  # 2) 폰트: 원본 텍스처(UITextures.fpk 안의 twcenmt*.dds)와 이름이 겹치면 fpk 쪽이 우선 로드되어
  #    글자가 깨지므로, 한글 DDS는 KoTwCenMT*.dds 고유 이름으로 넣고 ggxml이 그것을 가리키게 한다.
  #    게임이 쓰는 Base/Soft/Stroke 스타일도 한글 텍스처로 연결한다.
  local FD="$A/UI/Fonts/Tw Cent MT"
  for s in 14 16 18 20 22 24; do
    SZ="$s" perl -pe 'my $s=$ENV{SZ};
      s{src="TwCenMT${s}(Shadow)?\.dds"}{src="KoTwCenMT${s}$1.dds"}g;
      s{(<texture name="TwCenMT${s}Shadow"[^>]*/>)}{$1\n        <texture name="TwCenMT${s}Base" src="KoTwCenMT${s}.dds" allowcolor="1" alloweffects="1" inuse="1" />\n        <texture name="TwCenMT${s}Soft" src="KoTwCenMT${s}Shadow.dds" allowcolor="1" alloweffects="1" inuse="1" />\n        <texture name="TwCenMT${s}Stroke" src="KoTwCenMT${s}Shadow.dds" allowcolor="1" alloweffects="1" inuse="1" />}' \
      "$FONT_SRC/assets/UI/Fonts/Tw Cent MT/TwCenMT$s.ggxml" > "$TMP/TwCenMT$s.ggxml"
    xmllint --noout "$TMP/TwCenMT$s.ggxml"
    put "$TMP/TwCenMT$s.ggxml" "$FD/TwCenMT$s.ggxml"
  done
  for f in "$FONT_SRC"/resource/Common/*.dds; do
    put "$f" "$FD/Ko$(basename "$f")"
  done

  # 3) DLC 번역: 게임이 DLC 패키지(.Civ5Pkg)의 TextData 파일명을 Text/ 아래 모든 언어 폴더에서 읽으므로
  #    영어(en_US) 파일과 같은 이름·같은 하위 경로의 한국어 XML만 Text/KO_KR/ 에 추가한다.
  #    .Civ5Pkg, GameData, Lua, 실행 파일 등 텍스트 외 파일은 복사하지 않는다.
  local dn dsrc dst en f rel nok nskip seen=" "
  while IFS=$'\t' read -r dn dsrc; do
    case "$seen" in *" $dn "*) log "DLC $dn: 중복 소스 무시 ($dsrc)"; continue;; esac
    dst="$A/DLC/$dn/Gameplay/XML/Text"
    [ -d "$dst" ] || { log "DLC $dn: 게임에 미설치 → 건너뜀"; continue; }
    en=$(find "$dst" -maxdepth 1 -type d -iname en_us | head -1)
    [ -n "$en" ] || { log "DLC $dn: 영어 텍스트 폴더 없음 → 건너뜀"; continue; }
    seen="$seen$dn "; nok=0; nskip=0
    while IFS= read -r f; do
      rel="${f#$dsrc/}"
      if [ ! -e "$en/$rel" ]; then log "  제외(영어 짝 없음): $dn/$rel"; nskip=$((nskip+1)); continue; fi
      xmllint --noout "$f" 2>/dev/null || die "XML 문법 오류: $f"
      if grep -q -e UseExtendedFont -e FontName "$f"; then
        mkdir -p "$TMP/dlc/$dn/$(dirname "$rel")"
        sed -e '/UseExtendedFont/d' -e '/FontName/d' "$f" > "$TMP/dlc/$dn/$rel"; f="$TMP/dlc/$dn/$rel"
      fi
      put "$f" "$dst/KO_KR/$rel"; nok=$((nok+1))
    done < <(find "$dsrc" -type f -iname '*.xml')
    log "DLC $dn: 한국어 XML ${nok}개, 제외 ${nskip}개"
  done < <(dlc_sources)

  # 4) config.ini: Language = ko_KR (해당 한 줄만)
  if [ -f "$CONFIG_INI" ]; then
    if [ $DRY -eq 1 ]; then log "[dry-run] modified  config.ini: Language = $(sed -n 's/^Language = //p' "$CONFIG_INI") -> ko_KR"
    else
      cp -p "$CONFIG_INI" "$STATE_DIR/config.ini.orig"
      sed -e 's/^Language = .*/Language = ko_KR/' "$CONFIG_INI" > "$TMP/config.ini" && cat "$TMP/config.ini" > "$CONFIG_INI"
      printf 'config\t%s\t%s\t%s\n' "$CONFIG_INI" "-" "Language=ko_KR" >> "$MANIFEST"
    fi
  else log "경고: config.ini 없음 → 게임을 한 번 켰다 끈 뒤 다시 실행하세요"; fi

  [ $DRY -eq 1 ] && { log "dry-run 끝 (변경 없음)"; return; }
  log "설치 완료: $(($(wc -l < "$MANIFEST") - 1))개 항목. manifest: $MANIFEST"
  verify
}

verify() {
  [ -f "$MANIFEST" ] || die "manifest 없음 (설치되지 않음)"
  local bad=0 kind p o n
  while IFS=$'\t' read -r kind p o n; do
    [ "$kind" = kind ] && continue
    if [ "$kind" = config ]; then grep -q '^Language = ko_KR' "$p" || { log "불일치: config.ini Language"; bad=1; }; continue; fi
    [ -f "$p" ] && [ "$(sha "$p")" = "$n" ] || { log "불일치: $p"; bad=1; }
  done < "$MANIFEST"
  [ $bad -eq 0 ] && log "verify OK" || { log "verify 실패 (Steam 업데이트/무결성 검사로 되돌려졌을 수 있음)"; return 1; }
}

restore() {
  [ -f "$MANIFEST" ] || die "manifest 없음 (복구할 것 없음)"
  local kind p o n
  while IFS=$'\t' read -r kind p o n; do
    case "$kind" in
      added)    if [ $DRY -eq 1 ]; then log "[dry-run] delete $p"
                else rm -f "$p"; local d; d=$(dirname "$p")   # 비게 된 상위 폴더만 제거 (rmdir 은 빈 폴더만 지움)
                  while [ "${#d}" -gt "${#A}" ] && rmdir "$d" 2>/dev/null; do d=$(dirname "$d"); done
                fi ;;
      modified) [ $DRY -eq 1 ] && log "[dry-run] restore $p" || cp -p "$STATE_DIR/files/${p#/}" "$p" ;;
      config)   [ $DRY -eq 1 ] && log "[dry-run] Language = en_US" || sed -i '' 's/^Language = .*/Language = en_US/' "$p" ;;
    esac
  done < "$MANIFEST"
  [ $DRY -eq 1 ] && return
  mv "$STATE_DIR" "$STATE_DIR.restored-$(date +%Y%m%d%H%M%S)"
  log "복구 완료"
}

fingerprint() { # 설치된 파일의 (상대 경로, SHA-256) 목록을 정렬해 해시 → 참가자끼리 같으면 패치 구성이 같음
  [ -f "$MANIFEST" ] || die "manifest 없음 (설치되지 않음)"
  local list; list=$(awk -F'\t' 'NR>1 && $1!="config"{print $2"\t"$4}' "$MANIFEST" | sed "s#^$C/##" | LC_ALL=C sort)
  printf '%s\n' "$list" > "$STATE_DIR/fingerprint.txt"
  log "파일 $(printf '%s\n' "$list" | wc -l | tr -d ' ')개, fingerprint: $(printf '%s\n' "$list" | shasum -a 256 | cut -c1-16)"
  log "목록: $STATE_DIR/fingerprint.txt (다른 사람 것과 diff 로 비교 가능)"
}

report() {
  command -v python3 >/dev/null && python3 -I -c 'import sqlite3' 2>/dev/null || die "report 에는 python3 가 필요합니다 (xcode-select --install)"
  python3 -I "$SCRIPT_DIR/tools/civ5ko_report.py" "$A" "$CONFIG_DIR/cache"
}

case "$CMD" in
  check) DEPOT=""; check ;;
  install) DEPOT=""; install ;;
  reinstall) DEPOT=""; [ $DRY -eq 1 ] && die "reinstall 은 --dry-run 을 지원하지 않습니다. install --dry-run 으로 미리 보세요"
             [ -f "$MANIFEST" ] && restore; install ;;
  verify) verify ;;
  restore) restore ;;
  report) report ;;
  fingerprint) fingerprint ;;
  *) sed -n '2,15p' "$0"; exit 2 ;;
esac

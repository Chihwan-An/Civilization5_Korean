"""civ5-ko.sh report: 본편/DLC별 한국어 번역 커버리지와 실제 게임 로딩 여부.

사용: python3 -I civ5ko_report.py <Civilization V.app/Contents/Assets/Assets> <설정폴더/cache>
로컬 파일만 읽고 아무것도 바꾸지 않는다. 번역 문장 자체는 출력하지 않는다.
"""
import os
import re
import sqlite3
import sys
import xml.etree.ElementTree as ET
from collections import Counter

ASSETS, CACHE = sys.argv[1], sys.argv[2]


def read_rows(path):
    """(언어, 태그, 텍스트) 목록과 오류 메시지."""
    try:
        root = ET.parse(path).getroot()
    except Exception as e:  # noqa: BLE001 - 어떤 파싱 오류든 보고만 한다
        return [], str(e)
    out = []
    for table in root:
        m = re.match(r"Language_(\w+)$", table.tag)
        if not m:
            continue
        for row in table:
            tag = row.get("Tag")
            if tag is None:
                continue
            t = row.find("Text")
            out.append((m.group(1).upper(), tag, (t.text or "") if t is not None else ""))
    return out, None


def collect(paths):
    """언어별 {태그: 텍스트}, XML 오류 수, 같은 언어 안에서 두 번 이상 정의된 키 수, 파일 수."""
    table, errors, count, files = {}, 0, Counter(), 0
    for p in filter(None, paths):
        walk = [(os.path.dirname(p), [], [os.path.basename(p)])] if os.path.isfile(p) else os.walk(p)
        for dp, _, fs in walk:
            for f in fs:
                if not f.lower().endswith(".xml"):
                    continue
                files += 1
                rows, err = read_rows(os.path.join(dp, f))
                errors += err is not None
                for lang, tag, text in rows:
                    count[(lang, tag)] += 1
                    table.setdefault(lang, {})[tag] = text
    dups = sum(1 for (lang, _), n in count.items() if lang == "KO_KR" and n > 1)
    return table, errors, dups, files


def child(d, name):
    """대소문자 무시하고 하위 폴더 찾기 (en_US / EN_US 혼재)."""
    if not os.path.isdir(d):
        return None
    for e in os.listdir(d):
        if e.lower() == name.lower() and os.path.isdir(os.path.join(d, e)):
            return os.path.join(d, e)
    return None


def pkg_name(dlc_dir):
    for f in os.listdir(dlc_dir):
        if f.lower().endswith(".civ5pkg"):
            try:
                v = ET.parse(os.path.join(dlc_dir, f)).getroot().find("Name/Value")
                return v.text.strip() if v is not None and v.text else None
            except ET.ParseError:
                return None
    return None


def cache_rows(db, tags, newest_src):
    """게임 캐시 DB에 한국어 키가 실제로 들어갔는지. (상태문자열)"""
    if not os.path.exists(db):
        return "캐시 없음 (게임 실행 필요)"
    if newest_src and os.path.getmtime(db) < newest_src:
        return "미검증 (설치 후 게임 미실행)"
    try:
        con = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
        names = {r[0].lower(): r[0] for r in con.execute("select name from sqlite_master where type in ('table','view')")}
        t = names.get("language_ko_kr")
        if not t:
            return "한국어 테이블 없음"
        have = {r[0] for r in con.execute(f'select Tag from "{t}"')}
        con.close()
    except sqlite3.Error as e:
        return f"캐시 읽기 오류 ({e})"
    hit = len(tags & have)
    return f"로딩됨 {hit}/{len(tags)}" if hit else "로딩 안 됨 (0)"


def newest(paths):
    m = 0
    for p in paths:
        if os.path.isfile(p):
            m = max(m, os.path.getmtime(p))
        for dp, _, fs in os.walk(p):
            for f in fs:
                m = max(m, os.path.getmtime(os.path.join(dp, f)))
    return m


def line(label, en_paths, ko_paths, db):
    en, en_err, _, _ = collect(en_paths)
    ko, ko_err, dups, nfiles = collect(ko_paths) if ko_paths else ({}, 0, 0, 0)
    en, ko = en.get("EN_US", {}), ko.get("KO_KR", {})
    hit = [k for k in en if k in ko]
    same = sum(1 for k in hit if ko[k].strip() == en[k].strip() and re.search("[A-Za-z]{4}", en[k]))
    cov = f"{100 * len(hit) / len(en):.1f}%" if en else "-"
    game = cache_rows(db, set(hit), newest(ko_paths)) if hit else "해당 없음"
    need = "없음" if en and len(hit) == len(en) else ("번역 소스 필요" if not ko else "일부 누락")
    print(f"| {label} | {nfiles} | {len(en)} | {len(hit)} | {len(en) - len(hit)} | {same} | {dups} | {cov} | "
          f"{en_err + ko_err} | {game} | {need} |")


print("| 콘텐츠 | 한국어 파일 | 영어 키 | 대응 키 | 누락 | 영어 그대로 | 중복 키 | 커버리지 | XML 오류 | 실제 게임 로딩(캐시) | 조치 |")
print("|---|---|---|---|---|---|---|---|---|---|---|")
nt = os.path.join(ASSETS, "Gameplay/XML/NewText")
ko_base = [p for p in (child(nt, "KO_KR"), os.path.join(nt, "Korean.xml")) if p and os.path.exists(p)]
line("본편", [child(nt, "EN_US"), os.path.join(nt, "English.xml")], ko_base,
     os.path.join(CACHE, "Localization-Merged.db"))
dlc_root = os.path.join(ASSETS, "DLC")


def pkg_up(d):
    """가장 가까운 상위 .Civ5Pkg 이름 (신과 왕 안의 DLC 텍스트는 신과 왕 패키지에 속함)."""
    while len(d) > len(dlc_root):
        n = pkg_name(d)
        if n:
            return n
        d = os.path.dirname(d)
    return None


for dp, dirs, _ in sorted(os.walk(dlc_root)):
    dirs.sort()
    if not dp.replace("\\", "/").endswith("Gameplay/XML/Text"):
        continue
    en_dir, ko_dir = child(dp, "en_US"), child(dp, "KO_KR")
    if not en_dir:
        continue
    full = os.path.dirname(os.path.dirname(os.path.dirname(dp)))
    rel = os.path.relpath(full, dlc_root)
    name = pkg_up(full) or rel
    line(f"{rel} ({name})", [en_dir], [ko_dir] if ko_dir else [], os.path.join(CACHE, f"Localization-{name}.db"))
print()
print("- 표에 없는 DLC는 이 Mac에 설치되지 않은 것입니다.")
print("- '영어 그대로': 한국어 값이 영어 원문과 똑같은 키(고유명사 등 의도된 경우 포함).")
print("- '실제 게임 로딩': 게임이 만든 캐시 DB(Localization-*.db)에 한국어 키가 들어갔는지. 화면 표시는 직접 확인해야 합니다.")

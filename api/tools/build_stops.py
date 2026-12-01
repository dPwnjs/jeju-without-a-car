"""정류장 데이터 만들기: 공공데이터포털 파일 두 개 → data/stops.json

  data/raw/jeju_bus_stops_20221101.csv        제주특별자치도_버스정류소현황 (위치)
  data/raw/jeju_bus_stop_names_20240905.xlsx  제주특별자치도_버스정류장외국어번역정보 (영어 이름)

두 파일을 정류장 번호로 합칩니다. 번호가 안 맞으면 같은 한국어 이름의 영어 이름을 씁니다.
위치 파일이 2022년 자료라 번역 파일에만 있는 새 정류장(약 6%)은 위치가 없어 빠집니다.

실행 (api 폴더에서):  python -m tools.build_stops
"""

import csv
import json
from pathlib import Path

from openpyxl import load_workbook

DATA = Path(__file__).parent.parent / "data"
RAW_STOPS = DATA / "raw" / "jeju_bus_stops_20221101.csv"
RAW_NAMES = DATA / "raw" / "jeju_bus_stop_names_20240905.xlsx"
OUT = DATA / "stops.json"

# 공식 영어 이름이 없는 정류장 중 우리 안내에 쓰는 곳만 직접 붙입니다.
EXTRA_EN = {"월정해수욕장 입구": "Woljeong Beach Entrance"}


def tidy(name: str) -> str:
    """이름 안의 겹친 공백을 하나로."""
    return " ".join(str(name).split())


def read_names() -> tuple[dict, dict]:
    """번역 파일 → (번호별 {ko, en}, 한국어 이름별 en)"""
    sheet = load_workbook(RAW_NAMES, read_only=True).active
    rows = sheet.iter_rows(values_only=True)
    header = next(rows)
    col = {name: i for i, name in enumerate(header)}
    by_id, by_name = {}, {}
    for row in rows:
        stop_id, ko, en = row[col["버스정류장번호"]], row[col["버스정류장명"]], row[col["영어"]]
        if stop_id is None or not ko:
            continue
        ko, en = tidy(ko), tidy(en or "")
        by_id.setdefault(str(stop_id), {"ko": ko, "en": en})
        if en:
            by_name.setdefault(ko, en)
    return by_id, by_name


def build() -> list[dict]:
    by_id, by_name = read_names()
    stops = []
    with open(RAW_STOPS, encoding="cp949", newline="") as f:  # 원본이 cp949(한글 윈도우) 인코딩
        for row in csv.DictReader(f):
            if not row["정류소아이디"]:
                continue
            stop_id = str(int(float(row["정류소아이디"])))
            named = by_id.get(stop_id)
            ko = named["ko"] if named else tidy(row["정류소명"])  # 2024년 이름이 더 최신
            en = (named["en"] if named else "") or by_name.get(ko, "") or EXTRA_EN.get(ko, "")
            stops.append({"id": stop_id, "ko": ko, "en": en,
                          "lat": round(float(row["위도"]), 5), "lng": round(float(row["경도"]), 5)})
    return stops


if __name__ == "__main__":
    result = build()
    OUT.write_text(json.dumps(result, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    with_en = sum(1 for s in result if s["en"])
    print(f"정류장 {len(result)}곳 저장 (영어 이름 {with_en}곳) → {OUT}")

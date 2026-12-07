"""Supabase 표 `places` · `dramas` 를 data/places.json · dramas.json 으로 처음 채웁니다(supabase/migrations 를 먼저 적용).

이미 있는 id 는 건너뜁니다: 관리자가 고친 여행지를 덮어쓰지 않습니다. 여러 번 실행해도 됩니다.
실행: api 폴더에서 `python tools/seed_places.py` (api/.env 의 SUPABASE_* 를 씀)
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

from config import settings  # noqa: E402
from services.place_store import DRAMA_SEARCH, SupabaseStore, _seed, seed_dramas  # noqa: E402

if not settings.supabase_ready:
    sys.exit("api/.env 에 SUPABASE_URL · SUPABASE_PUBLISHABLE_KEY · SUPABASE_SECRET_KEY 가 필요합니다.")
rows = _seed()
added = SupabaseStore().seed(rows)
print(f"places.json {len(rows)}곳 중 {added}곳을 새로 넣었습니다(나머지는 이미 있음).")
dramas = seed_dramas()
added = SupabaseStore("dramas", DRAMA_SEARCH).seed(dramas)
print(f"dramas.json {len(dramas)}개 중 {added}개를 새로 넣었습니다(나머지는 이미 있음).")

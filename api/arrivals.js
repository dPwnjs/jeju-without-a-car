// Vercel serverless function: live bus arrivals for one Jeju bus stop.
// Usage: /api/arrivals?station=406000324        (add &debug=1 to see the raw response)
// Source: Jeju Bus Information System open API (bus.jeju.go.kr), no API key needed.

const SOURCES = [
  id => `http://bus.jeju.go.kr/api/searchArrivalInfoList.do?station_id=${id}`,
  id => `https://bus.jeju.go.kr/api/searchArrivalInfoList.do?station_id=${id}`
];

// Field names are matched loosely because the API's wrapper and field names are not documented in English.
const KEYS = {
  route:  ["ROUTE_NUM", "ROUTE_NO", "ROUTE_NM", "ROUTE_NAME", "routeNum", "routeNo", "routeNm"],
  mins:   ["PREDICT_TRAV_TM", "PREDICT_TM", "ARRV_PREDICT_TM", "REMAIN_TM", "REMAIN_TIME", "ARR_TIME", "arrTime", "predictTime"],
  stops:  ["REMAIN_STATION", "REMAIN_STATION_CNT", "REMAIN_STN_CNT", "REMAIN_STOP", "remainStation"],
  toward: ["ROUTE_SUB_NM", "DEST_NM", "DESTINATION", "END_STATION_NM", "LAST_STATION_NM", "DIR_NM", "routeSubNm"],
  now:    ["CURR_STATION_NM", "CURRENT_STATION_NM", "NOW_STATION_NM", "currStationNm"],
  low:    ["LOW_PLATE_TP", "LOW_FLOOR", "LOW_PLATE_YN", "lowPlateTp"]
};

function pick(row, names) {
  for (const n of names) if (row[n] !== undefined && row[n] !== null && row[n] !== "") return row[n];
  const lower = Object.fromEntries(Object.entries(row).map(([k, v]) => [k.toLowerCase(), v]));
  for (const n of names) { const v = lower[n.toLowerCase()]; if (v !== undefined && v !== null && v !== "") return v; }
  return null;
}

// Find the first array of objects anywhere in the response.
function findRows(node, depth = 0) {
  if (depth > 6 || node === null || typeof node !== "object") return null;
  if (Array.isArray(node)) {
    if (node.length && typeof node[0] === "object" && !Array.isArray(node[0])) return node;
    for (const x of node) { const r = findRows(x, depth + 1); if (r) return r; }
    return null;
  }
  for (const v of Object.values(node)) { const r = findRows(v, depth + 1); if (r) return r; }
  return null;
}

async function getJson(url) {
  const ctrl = new AbortController();
  const t = setTimeout(() => ctrl.abort(), 8000);
  try {
    const r = await fetch(url, { signal: ctrl.signal, headers: { "Accept": "application/json" } });
    const text = await r.text();
    return { status: r.status, text, json: (() => { try { return JSON.parse(text); } catch { return null; } })() };
  } finally { clearTimeout(t); }
}

module.exports = async (req, res) => {
  const station = String((req.query && req.query.station) || "");
  const debug = req.query && req.query.debug === "1";
  if (!/^\d{6,12}$/.test(station)) {
    res.status(400).json({ error: "station must be a Jeju bus stop number, e.g. 406000324" });
    return;
  }

  let last = null;
  for (const make of SOURCES) {
    try {
      const r = await getJson(make(station));
      last = r;
      if (!r.json) continue;
      const rows = findRows(r.json) || [];
      const buses = rows.map(row => {
        let mins = pick(row, KEYS.mins);
        mins = mins === null ? null : Number(mins);
        if (mins !== null && !Number.isFinite(mins)) mins = null;
        if (mins !== null && mins > 180) mins = Math.round(mins / 60);   // looks like seconds
        const stops = pick(row, KEYS.stops);
        return {
          route: pick(row, KEYS.route),
          mins,
          stops: stops === null ? null : Number(stops),
          toward: pick(row, KEYS.toward),
          now: pick(row, KEYS.now),
          low: pick(row, KEYS.low)
        };
      }).filter(b => b.route !== null || b.mins !== null)
        .sort((a, b) => (a.mins ?? 999) - (b.mins ?? 999));

      res.setHeader("Cache-Control", "s-maxage=15, stale-while-revalidate=15");
      const out = { station, updated: new Date().toISOString(), buses };
      if (debug) { out.fields = rows[0] ? Object.keys(rows[0]) : []; out.raw = r.json; }
      res.status(200).json(out);
      return;
    } catch (e) {
      last = { error: String(e && e.message || e) };
    }
  }
  res.status(502).json({ error: "Couldn't reach the Jeju bus information server.", detail: debug ? last : undefined });
};

"""decbatchhidesb: country rows only (no text). "every" rows take the every-country list, "every_but_es" the same list
without ES; "us7" and "territories" rows keep their live list and add the seven codes in US7."""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import loaded_order, B
IDGROUPS = {
 "every": [
  "es-dec-venceremos",
  "bs-dec-roeni-roeni",
  "nld-dec-de-heilige-schrift-petrus-canisiusvertaling-1939-bible",
  "en-dec-two-speeches",
  "ja-dec-70597b35dc",
  "ja-dec-ab455990d6",
  "vi-dec-ai-viet-su-ky-toan-thu-i",
  "vi-dec-ai-viet-su-ky-toan-thu-ii",
  "bn-dec-20a7c10f47",
  "bn-dec-megastheneser-bharat-bibaran",
  "ta-dec-c0abec26de",
  "bn-dec-69292a5673",
  "he-dec-psalm-151",
  "ro-dec-artele-si-umanitatea-de-azi",
  "ro-dec-moartea-noastra-laica",
  "en-dec-hirohito-surrender-broadcast"
 ],
 "every_but_es": [
  "es-dec-himno-de-aragon"
 ],
 "us7": [
  "vi-dec-suong-thang-tam",
  "vi-dec-ba-nguoi-ban",
  "vi-dec-bay-bong-lua-lep-2",
  "vi-dec-cau-vang",
  "vi-dec-chi-pheo",
  "vi-dec-con-meo-mat-ngoc",
  "vi-dec-ngheo-nhu-giop",
  "vi-dec-nhung-tre-khon-nan",
  "vi-dec-nu-cuoi",
  "tr-dec-madonna-in-a-fur-coat",
  "he-dec-948b0b5f82",
  "ru-dec-bolsevik-parti-mars",
  "es-dec-para-no-dejar-en-pie-ningun-ladrillo-que-no-sea-peronista",
  "he-dec-prayer-for-the-welfare-of-the-state-of-israel",
  "id-dec-menuju-republik-indonesia",
  "te-dec-konangi",
  "ta-dec-9c15bba85d",
  "ta-dec-66e24aa06d",
  "ta-dec-b5af815283",
  "en-dec-the-urantia-book"
 ],
 "territories": [
  "es-dec-antonio-machado-obras-escogidas",
  "es-dec-decreto-de-constitucion-de-la-junta-de-defensa-nacional",
  "es-dec-discurso-contra-la-ley-espanola-de-divorcio-de-1932",
  "es-dec-el-rayo-que-no-cesa",
  "es-dec-elegia-a-ramon-sije",
  "es-dec-federico-garcia-lorca-obras-escogidas",
  "es-dec-jose-ortega-y-gasset-obras-escogidas",
  "es-dec-miguel-de-unamuno-obras-escogidas-43b9e451",
  "es-dec-mis-ojos",
  "es-dec-a-los-obreros-rusos",
  "es-dec-discurso-del-4-de-noviembre-de-1936",
  "es-dec-la-falange-ante-las-elecciones-de-1936",
  "es-dec-ramiro-de-maeztu-obras-escogidas",
  "es-dec-san-manuel-bueno-martir"
 ]
}
US7 = {"US", "AS", "GU", "MP", "PR", "UM", "VI"}
G = IDGROUPS
EVERY = set(next(json.loads(x)["hidden_in_countries"] for x in gzip.open(f"{B}/works-dechidesa.jsonl.gz", "rt", encoding="utf-8")
                 if len(json.loads(x).get("hidden_in_countries", [])) > 200))
IDS = G["every"] + G["every_but_es"] + G["us7"] + G["territories"]
latest, gone = {}, set()
for p in loaded_order():
    for line in gzip.open(os.path.join(B, f"works-{p}.jsonl.gz"), "rt", encoding="utf-8"):
        if not any(i in line[:400] for i in IDS): continue
        r = json.loads(line)
        if r.get("id") not in IDS: continue
        if r.get("delete") or r.get("withdraw"): gone.add(r["id"])
        latest.setdefault(r["id"], {}).update({k: r[k] for k in ("title", "author", "language", "source_url", "hidden_in_countries") if k in r and r[k] is not None})
assert set(latest) == set(IDS) and not gone, (set(IDS) - set(latest), gone)
with gzip.open(sys.argv[1], "wt", encoding="utf-8") as f:
    for i in IDS:
        b = latest[i]; h = b.get("hidden_in_countries") or []
        if isinstance(h, str): h = re.findall(r"[A-Z]{2}", h)
        c = (EVERY | set(h)) if i in G["every"] else (EVERY - {"ES"}) if i in G["every_but_es"] else set(h) | US7
        f.write(json.dumps(dict(id=i, title=b["title"], author=b["author"], language=b["language"], source_url=b.get("source_url"),
                                details_only=True, flags_only=True, chapters=[], hidden_in_countries=sorted(c)), ensure_ascii=False) + "\n")
print(len(IDS), "rows,", len(EVERY), "countries in the every list")

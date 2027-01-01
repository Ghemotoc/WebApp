"""decbatchhides: country rows only (no text). Each row keeps its live hidden list and adds the seven codes in US7."""
import gzip, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from live_now import loaded_order, B
US7 = {"US", "AS", "GU", "MP", "PR", "UM", "VI"}
IDS = ['ar-dec-1e6438b22d',
       'as-dec-9187904906',
       'as-dec-abasan',
       'as-dec-buddhadev',
       'as-dec-deva-dhwani-ed-1',
       'as-dec-karengar-ligiri-ed-1',
       'as-dec-labhita',
       'as-dec-mahapurush-sankardevar-bani',
       'as-dec-mahasoti-joimoti',
       'as-dec-mahatmar-sankshipto-jibani',
       'as-dec-naga-konwar-ed-2',
       'as-dec-sahitya-aaru-prem',
       'as-dec-tarunram-phukan',
       'az-dec-azerbaijani-poet-nizami',
       'bn-dec-10ba7f6090',
       'bn-dec-4bbe232c3a',
       'bn-dec-a254011976',
       'bn-dec-afaganisthana-bhramana',
       'bn-dec-ajker-america',
       'bn-dec-amar-dekha-russia',
       'bn-dec-bharatiya-prachin-chitrakala',
       'bn-dec-buxa-camp',
       'bn-dec-jagannather-rath',
       'bn-dec-mau-mauer-deshe',
       'bn-dec-negro-jatir-nutan-jiban',
       'bn-dec-rishi-rabindranath',
       'gu-dec-d8e85732ef',
       'gu-dec-kalyanika',
       'id-dec-kabesarannja-khong-hoe-tjoe',
       'id-dec-kerikil-tadjam-dan-jang-terampas-dan-jang-putus',
       'id-dec-rentjana-ekonomi',
       'id-dec-sitoeasi-politik-loear-dan-dalam-negeri',
       'ml-dec-61d8b998c5',
       'ml-dec-93f6841c2b',
       'ml-dec-ef9b02d8cd',
       'mr-dec-3a5a26d3ce',
       'mr-dec-5162010cb2',
       'mr-dec-7b311bb554',
       'pa-dec-f84d5358bf',
       'pa-dec-nawan-jahan',
       'ta-dec-00e5a83300',
       'ta-dec-43038db276',
       'ta-dec-62885d513c',
       'ta-dec-d60a1742c1',
       'ta-dec-sivagamiyin-sapatham',
       'te-dec-2eea38f731',
       'te-dec-588d83d513',
       'te-dec-6178766009',
       'te-dec-71fc50009b',
       'te-dec-andhrula-sanghika-charitra',
       'te-dec-gona-gannareddy',
       'te-dec-musalamma-maranamu',
       'te-dec-raja-bahadur-venkatarama-reddy-jeevita-charitra',
       'zh-dec-d0a1dea4df',
       'fr-dec-le-phenomene-humain',
       'de-dec-the-night-is-nearly-over',
       'es-dec-amanecer',
       'es-dec-la-ultima-erranza',
       'pt-dec-o-precursor-do-abolicionismo-no-brasil',
       'pt-dec-vidas-seccas',
       'ro-dec-revolutia-nazista-si-literele-germane',
       'ml-dec-thapthahridayam']
KEYS = ("title", "author", "language", "source_url", "hidden_in_countries")
latest, gone = {}, set()
for p in loaded_order():
    for line in gzip.open(os.path.join(B, f"works-{p}.jsonl.gz"), "rt", encoding="utf-8"):
        if not any(i in line[:400] for i in IDS): continue
        r = json.loads(line)
        if r.get("id") not in IDS: continue
        if r.get("delete") or r.get("withdraw"): gone.add(r["id"])
        latest.setdefault(r["id"], {}).update({k: r[k] for k in KEYS if k in r and r[k] is not None})
assert set(latest) == set(IDS) and not gone, (set(IDS) - set(latest), gone)
out = sys.argv[1]
with gzip.open(out, "wt", encoding="utf-8") as f:
    for i in IDS:
        b = latest[i]; h = b.get("hidden_in_countries") or []
        if isinstance(h, str): h = re.findall(r"[A-Z]{2}", h)
        f.write(json.dumps(dict(id=i, title=b["title"], author=b["author"], language=b["language"], source_url=b["source_url"],
                                details_only=True, flags_only=True, chapters=[], hidden_in_countries=sorted(set(h) | US7)), ensure_ascii=False) + "\n")
print(len(IDS), "rows")

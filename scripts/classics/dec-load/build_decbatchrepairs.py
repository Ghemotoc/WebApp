# decbatchrepairs: whole-row repairs of live books where the build lost the author's text or left a stub.
# Each repair starts from the live row (every loaded patch applied, live chapter-title changes applied), puts
# back text taken from the cached source at its place, and proves that every old word stays in order.
# Rows carry "moves_from" (and "moves_md5"), so the loader's move guard skips a book whose moved chapters
# hold a like, a comment or a reading place. No country list is carried (Quinn, 1 Jan 2027).
# Coordinator, 1 Jan 2027 10:36 and 10:42 UTC; Robert's yes for the batch 09:43:58 UTC.
# Usage: build_decbatchrepairs.py <pg cache dir> <dir for before-copies and the table (laptop only)>
import gzip, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from patch_rows import as_stored, md5  # noqa: E402
import pg_text  # noqa: E402
from live_now import live  # noqa: E402  every loaded patch applied, live chapter-title changes applied
R = os.path.expanduser('~/Ghemotoc/classics-bulk-dec'); B = f'{R}/content/classics/bulk-2026-11'
PG, OUT = sys.argv[1:3]
PACK = 'decbatchrepairs'
norm = lambda s: re.sub(r'[^\w]+', ' ', (s or '').lower()).split()
CAPS = re.compile(r"[A-Z][A-Z ,.'’!?;:-]{3,}")


def source_lines(n):
    return open(f'{PG}/{n}.txt', encoding='utf-8', errors='replace').read().replace('\r\n', '\n').split('\n')


def body_of(lines):
    """Source lines as our bodies hold them: blank-line blocks, page marks ({18}) and pictures out, verse keeps its lines."""
    text = '\n'.join(lines)
    text = re.sub(r'(?m)^\s*\{\d+\}\s*$', '', text)
    text = re.sub(r'\s*\{\d+\}\s*', ' ', text)
    blocks = pg_text.clean_blocks(pg_text.paragraphs(text))
    return '\n\n'.join(pg_text.block_markdown(b) for b in blocks)


def chapters_from(lines, a, b, skip=()):
    """Lines a..b (1-based, both in) cut at their one-line capital headings; headings with no text under them
    (a part title such as "SELECTIONS FROM THE PSALMS") are dropped."""
    seg = lines[a - 1:b]
    heads = [k for k, l in enumerate(seg) if CAPS.fullmatch(l.strip()) and (k == 0 or not seg[k - 1].strip())
             and (k + 1 >= len(seg) or not seg[k + 1].strip())]
    out = []
    for j, k in enumerate(heads):
        e = heads[j + 1] if j + 1 < len(heads) else len(seg)
        t, body = seg[k].strip(), body_of(seg[k + 1:e])
        if t in skip or not body.strip(): continue
        out.append(dict(title=t, body=body))
    return out


def one_chapter(lines, a, b, title):
    return dict(title=title, body=body_of(lines[a - 1:b]))


def whole(row, chapters, moves_from, **extra):
    w = {k: v for k, v in row.items() if not k.endswith(('_from', '_to')) and not k.startswith('patch')
         and k not in ('hidden_in_countries', 'chapters', 'moves_from', 'moves_md5')}
    w.update(extra)
    w['chapters'] = chapters
    w['moves_from'] = moves_from
    if moves_from <= len(chapters):
        w['moves_md5'] = md5(as_stored(chapters[moves_from - 1]['body'], row.get('language')))
    return w


def kept_in_order(old, new):
    """Every word of the old chapters is in the new ones, in the same order (new words may stand between)."""
    it = iter(w for c in new for w in norm(c['body']))
    return all(any(x == w for x in it) for c in old for w in norm(c['body']))


def main():
    ids = ['en-dec-the-story-of-prince-fairyfoot', 'en-dec-the-bible-story', 'en-dec-geology-and-revelation']
    M = live(ids)
    rows, before, table = [], [], []

    # 1. Little Saint Elizabeth and Other Stories (source 10466): the builder kept only the story with the
    #    book's title. All four stories, in the source's order; the publisher's prefatory note stays out.
    i = ids[0]; o = M[i]; row, ch = o['row'], [dict(c) for c in o['chapters']]
    L = source_lines(10466)
    at = {t: k + 1 for k, l in enumerate(L) for t in [l.strip()] if t in
          ('LITTLE SAINT ELIZABETH', 'THE PROUD LITTLE GRAIN OF WHEAT', 'BEHIND THE WHITE BRICK', 'PART I')}
    first = [k + 1 for k, l in enumerate(L) if l.strip() == 'LITTLE SAINT ELIZABETH'][-1]  # the story, not the title page
    fairy = [k + 1 for k, l in enumerate(L) if l.strip() == 'THE STORY OF PRINCE FAIRYFOOT'][0]
    grain, brick = at['THE PROUD LITTLE GRAIN OF WHEAT'], at['BEHIND THE WHITE BRICK']
    end = next(k + 1 for k, l in enumerate(L) if l.startswith('*** END OF THE PROJECT GUTENBERG'))
    new = [one_chapter(L, first + 1, fairy - 1, 'LITTLE SAINT ELIZABETH')]
    new += [dict(title=f"THE STORY OF PRINCE FAIRYFOOT, {c['title']}", body=c['body']) for c in ch]
    new += [one_chapter(L, grain + 1, brick - 1, 'THE PROUD LITTLE GRAIN OF WHEAT'),
            one_chapter(L, brick + 1, end - 1, 'BEHIND THE WHITE BRICK')]
    assert [c['body'] for c in new[1:4]] == [c['body'] for c in ch] and kept_in_order(ch, new), i
    blurb = ("Four stories by Frances Hodgson Burnett: a French-born heiress in New York who longs to give her "
             "fortune to the poor, a prince with small feet in a land that admires large ones, a proud grain of wheat, "
             "and a girl who goes up the chimney behind the white brick.")
    assert len(blurb) <= 300
    rows.append(whole(row, new, 1, title='Little Saint Elizabeth and Other Stories', was_title=row['title'], blurb=blurb,
                     kind='short_story', first_published=1888))  # the volume's year, on its title page)
    before.append(o['row'] | {'chapters': o['chapters']})
    table.append(dict(id=i, what='whole volume', before=[c['title'] for c in ch],
                      after=[(c['title'], len(norm(c['body']))) for c in new]))

    # 2. The Bible Story (source 32736), volume five: "THE POETRY OF THE BIBLE", "THE BOOK OF PSALMS" and the
    #    psalms from "THE RIGHTEOUS MAN" to "SHOW ME THY WAYS" were cut with the contents list. They go back after
    #    chapter 222 (that volume's PREFACE); the psalms go in one chapter, as our neighbouring psalm chapters hold several.
    i = ids[1]; o = M[i]; row, ch = o['row'], [dict(c) for c in o['chapters']]
    L = source_lines(32736)
    find = lambda t, after: next(k + 1 for k, l in enumerate(L) if k + 1 > after and l.strip() == t)
    vol5 = find('VOLUME FIVE', 0)
    poetry, book, righteous = find('THE POETRY OF THE BIBLE', vol5), find('THE BOOK OF PSALMS', vol5), find('THE RIGHTEOUS MAN', vol5)
    walked = find('I HAVE WALKED IN THY TRUTH', vol5)
    sel = [k + 1 for k, l in enumerate(L) if poetry < k + 1 < righteous and l.strip() == 'SELECTIONS FROM THE PSALMS']
    assert ch[221]['title'] == 'PREFACE' and ch[222]['title'] == 'I HAVE WALKED IN THY TRUTH', i
    psalms = body_of(L[righteous - 1:walked - 1])  # the inner psalm headings stay as lines, like chapter 223's
    ins = [one_chapter(L, poetry + 1, sel[0] - 1, 'THE POETRY OF THE BIBLE'),
           one_chapter(L, book + 1, sel[1] - 1, 'THE BOOK OF PSALMS'),
           dict(title='THE RIGHTEOUS MAN', body=re.sub(r'^THE RIGHTEOUS MAN\n\n', '', psalms))]
    new = ch[:222] + ins + ch[222:]
    assert kept_in_order(ch, new) and len(new) == len(ch) + 3, i
    rows.append(whole(row, new, 223)); before.append(o['row'] | {'chapters': o['chapters']})
    table.append(dict(id=i, what='three chapters back after chapter 222',
                      added=[(c['title'], len(norm(c['body']))) for c in ins]))

    # 3. Geology and Revelation: chapter 70 is the American editor's heading with no text (Dana's appendix is out).
    i = ids[2]; o = M[i]; row, ch = o['row'], [dict(c) for c in o['chapters']]
    assert len(ch) == 70 and ch[69]['title'] == 'APPENDIX TO THE AMERICAN EDITION.' and len(ch[69]['body']) < 200, i
    rows.append(whole(row, ch[:69], 70)); before.append(o['row'] | {'chapters': o['chapters']})
    table.append(dict(id=i, what='empty last chapter dropped', dropped=ch[69]))

    os.makedirs(f'{OUT}/parts', exist_ok=True)  # the pack is put together by pack_decbatchrepairs.py
    with gzip.open(f'{OUT}/parts/threebooks.jsonl.gz', 'wt', encoding='utf-8') as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + '\n')
    os.makedirs(OUT, exist_ok=True)
    with gzip.open(f'{OUT}/{PACK}-before.jsonl.gz', 'wt', encoding='utf-8') as f:
        for r in before: f.write(json.dumps(r, ensure_ascii=False) + '\n')
    json.dump(table, open(f'{OUT}/{PACK}-table.json', 'w'), ensure_ascii=False, indent=1)
    for t in table: print(json.dumps(t, ensure_ascii=False)[:600])


main()

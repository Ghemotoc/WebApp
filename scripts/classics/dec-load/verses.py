"""Bibles whose e-text writes every verse as "001:002 text" or "01:001:002 text": a heading for each
Bible chapter and a line for each verse ("2 text"), as in the eBible texts, with the story's chapters cut at
Bible books. A verse's wrapped lines are joined; where the e-text indents verse as poetry its lines stay.
The words don't change: only the numbers lose their zeros and the chapter number moves to the heading.
Used by relayout.py (19 Dec 2026).
"""
import re

VERSE = re.compile(r"(?m)^(?:(\d{1,2}):)?0*(\d{1,3}):0*(\d{1,3})(?=\s|$|--)([ \t]*)")
LIMIT = 60000


def verses(text):
    """[(text before the first verse), (bible chapter, verse, text, raw gap)...]"""
    marks = list(VERSE.finditer(text))
    out = []
    for this, after in zip(marks, marks[1:] + [None]):
        chapter, verse, gap = int(this[2]), int(this[3]), this[4]
        raw = text[this.end():after.start() if after else len(text)]
        while True:  # the next verse's number may stand inside the line ("... 1:15 And let them be")
            inside = re.search(rf"(?<![\d:])(?:\d\d:)?0*(?:{chapter}:0*{verse + 1}|{chapter + 1}:0*1)(?![\d:])\s+", raw)
            if not inside:
                break
            out.append((chapter, verse, raw[:inside.start()].rstrip(), gap))
            number = re.findall(r"\d+", inside[0])[-2:]
            chapter, verse, raw = int(number[0]), int(number[1]), raw[inside.end():]
        out.append((chapter, verse, raw, gap))
    return (text[:marks[0].start()] if marks else text), out


def settle(found):
    """Numbers the e-text mistyped, or gave by another edition's chapter: the text and order stay.
    (c+1, v+1) right after (c, v) is the edition's own c:v+1; one verse under a wrong chapter or a
    repeated number takes the number its neighbours leave for it."""
    out, changed = [], []
    for position, (chapter, verse, text, gap) in enumerate(found):
        after = found[position + 1][:2] if position + 1 < len(found) else None
        if out:
            c, v = out[-1][:2]
            new = None
            if verse == v + 1 and chapter == c + 1:
                new = (c, verse)
            elif verse == v + 1 and chapter != c and after == (c, v + 2):
                new = (c, verse)
            elif chapter == c and (verse == v or verse == v + 2 and after == (c, verse)):
                new = (c, v + 1)
            elif chapter == c and verse == 1 and v > 1 and after == (c + 1, 2):
                new = (c + 1, 1)
            if new:
                changed.append(f"{chapter}:{verse} is {new[0]}:{new[1]}")
                chapter, verse = new
        out.append((chapter, verse, text, gap))
    return out, changed


def tidy(text, poetry):
    """(the verse on one line or as poetry lines, whatever follows it after a blank line)"""
    first, *rest = re.split(r"\n[ \t]*\n", text.strip("\n"))
    lines = [line.strip() for line in first.split("\n") if line.strip()]
    body = ("  \n" if poetry else " ").join(lines)
    return re.sub(r"(?<=\S)  +(?!\n)", " ", body), [r.strip() for r in rest if r.strip()]


def rebuild(work, name):
    """The story's chapters again, cut at Bible books: name(position, blocks before its first verse) gives
    (the book's title, the blocks to keep above its first chapter)."""
    # A first verse printed in capitals had been taken for a chapter title: it goes back to the text.
    def titled(chapter):
        title = re.sub(r"^0\$:(\d{3}:\d{3})", r"\1", chapter["title"])  # a slip in one e-text ("0$:001:001")
        first = VERSE.match(title) and not re.search(r"\(part (?!1\))\d+\)$", title)
        return (re.sub(r" \(part 1\)$", "", title) + "\n\n" if first else "") + chapter["body"]
    text = "\n\n".join(titled(c) for c in work["chapters"])
    text = re.sub(r"(?m)^0\$:(\d{3}:\d{3})", r"\1", text)
    front, found = verses(text)
    found, odd = settle(found)
    books, pending, previous = [], [b.strip() for b in front.split("\n\n") if b.strip()], None
    for position, (chapter, verse, raw, gap) in enumerate(found):
        if not books or (chapter, verse) == (1, 1) or chapter < previous[0]:
            title, keep = name(len(books), pending)
            books.append({"title": title, "keep": keep, "chapters": []})
        elif (chapter, verse) not in ((previous[0], previous[1] + 1), (previous[0] + 1, 1)):
            odd.append(f"{books[-1]['title']} {previous[0]}:{previous[1]} -> {chapter}:{verse}")
        if not books[-1]["chapters"] or books[-1]["chapters"][-1][0] != chapter:
            books[-1]["chapters"].append((chapter, []))
        body, rest = tidy(raw, len(gap) > 1)
        lines = books[-1]["chapters"][-1][1]
        if body:  # a verse the edition gives only in a footnote has no number of its own
            lines.append(f"{verse} {body}")
        pending, previous = [], (chapter, verse)
        ends_book = position + 1 == len(found) or found[position + 1][:2] == (1, 1) or found[position + 1][0] < chapter
        if ends_book:
            pending = rest
        else:  # a stanza break inside the verse, or a heading between verses
            lines += ["\n" + re.sub(r"[ \t]*\n[ \t]*", "  \n" if len(gap) > 1 else " ", block) for block in rest]
    stories = []
    for book in books:
        parts = [[]]
        for number, lines in book["chapters"]:
            block = f"### {number}\n\n"
            for at, line in enumerate(lines):  # verses on lines of their own; a stanza break is a blank line
                block += ("" if at == 0 else "\n" if line.startswith("\n") else "  \n") + line
            if parts[-1] and sum(len(b) for _, b in parts[-1]) + len(block) > LIMIT:
                parts.append([])
            parts[-1].append((number, block))
        for position, part in enumerate(parts):
            first, last = part[0][0], part[-1][0]
            title = book["title"] if len(parts) == 1 else f"{book['title']} {first}" + (f"–{last}" if last != first else "")
            above = book["keep"] if position == 0 else []
            stories.append({"title": title, "body": "\n\n".join(above + [b for _, b in part])})
    return stories, books, odd, pending

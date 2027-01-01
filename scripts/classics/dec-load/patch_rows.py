"""Make "patch" rows (load-classic.sql Step 1b3): per chapter a position, the md5 of the text before and
after, and changes [position, old, new] of at most 30 characters each, counted in characters from 0.
No chapter text goes into a patch row."""
import difflib, hashlib, re

TOKEN = re.compile(r"\s+|\S+")


ROMANIAN = {"ro", "ron", "rum", "mo", "mol"}


def as_stored(body, language):
    """The chapter text as the database keeps it: the loader runs every chapter through
    check_chapter_text_for_language(), which turns ş ţ Ş Ţ into ș ț Ș Ț in Romanian (and only there)."""
    if (language or "").lower() in ROMANIAN:
        return body.translate(str.maketrans("şţŞŢ", "șțȘȚ"))
    return body


def md5(text):
    return hashlib.md5(text.encode("utf-8")).hexdigest()


def changes(old, new):
    """The character changes that turn old into new, each at most 30 characters; ValueError otherwise."""
    a, b = TOKEN.findall(old), TOKEN.findall(new)
    offsets, at = [], 0
    for token in a:
        offsets.append(at); at += len(token)
    offsets.append(at)
    found = []
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if tag == "equal":
            continue
        start, old_part, new_part = offsets[i1], "".join(a[i1:i2]), "".join(b[j1:j2])
        # Trim what the two parts share at either end, so the change is as small as it can be.
        head = 0
        while head < min(len(old_part), len(new_part)) and old_part[head] == new_part[head]:
            head += 1
        tail = 0
        while tail < min(len(old_part), len(new_part)) - head and old_part[-1 - tail] == new_part[-1 - tail]:
            tail += 1
        old_piece, new_piece = old_part[head:len(old_part) - tail], new_part[head:len(new_part) - tail]
        if len(old_piece) > 30 or len(new_piece) > 30:
            raise ValueError(f"a change at {start + head} is longer than 30 characters")
        found.append([start + head, old_piece, new_piece])
    # Check: applying them, last first, gives the new text.
    text = old
    for position, old_piece, new_piece in sorted(found, reverse=True):
        assert text[position:position + len(old_piece)] == old_piece
        text = text[:position] + new_piece + text[position + len(old_piece):]
    assert text == new
    return found


def patch_row(row, new_bodies):
    """row: the live row (finding fields and chapters); new_bodies: {position: new text}, made from the
    stored text (as_stored). Returns the patch row."""
    entries = []
    for position, body in sorted(new_bodies.items()):
        old = as_stored(row["chapters"][position - 1]["body"], row.get("language"))
        if as_stored(body, row.get("language")) != body:
            raise ValueError(f"{row['id']}: the new text of chapter {position} has letters the database would change")
        if old == body:
            continue
        entries.append({"position": position, "before_md5": md5(old), "after_md5": md5(body), "changes": changes(old, body)})
    finding = {key: row[key] for key in ("id", "title", "author", "language", "source_url", "translator_name") if row.get(key)}
    return dict(finding, patch=entries, chapters=[])

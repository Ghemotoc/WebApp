"""The rule for a print line end that may be joined inside a paragraph (a "line_ends" patch, load-classic.sql
Step 1b3, which checks the same rule in SQL; Quinn, 1 Jan 2027). Used by build_decproselines.py and the tests.
A line end is two spaces and a new line. It may become one space only when:
- the sign before it is not a space, tab, new line, hyphen, dash or soft hyphen;
- the next 40 signs don't start with a space or tab, a list mark (- * +) and a space or tab, digits with a
  point or closing bracket (one backslash may stand between), a backslash, #, >, a picture (![), a bar (|),
  or a divider (three or more of - * _ =, spaces or tabs between, then the end of the line)."""
import re

BEFORE_REFUSED = set(" \t\n") | {"-", "\u2010", "\u2011", "\u2013", "\u2014", "\u00ad"}
NEXT_REFUSED = re.compile(r"^([-*+][ \t]|[0-9]+\\?[.)]|\\|#|>|!\[|\||([-*_=][ \t]*){3,}(\n|$))")


def may_join(before, after):
    """before: the sign before the two spaces; after: the text after the new line."""
    head = after[:40]
    return bool(before) and before not in BEFORE_REFUSED and bool(head) and head[0] not in " \t\n" and not NEXT_REFUSED.match(head)

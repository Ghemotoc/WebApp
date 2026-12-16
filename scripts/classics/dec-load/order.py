"""The order the December groups are worked in: smallest first, so loads start early (brief, 16 Dec 2026)."""

GROUPS = [
    "Sub-Saharan Africa", "Caribbean", "Gaiman's sources", "Also to find", "Scripture", "Ancient",
    "Myths and legends", "Fairy tales and folklore", "Science", "Women writers and pen names",
    "African American women writers", "Christmas carols", "Hymns", "Anthems",
    "Only on Gallica DBNL Cervantes", "Arabic and Persian", "Latin America", "Spain", "World non-fiction",
    "Religious other works", "Russian classics", "Science fiction", "Romanian", "Romanian interwar",
    "Romanian anthologies", "Asia", "Anthems recheck", "Brazilian anthems",
]


def groups_in_order():
    """Every group of the December list, in the order they are downloaded, built and loaded."""
    return list(GROUPS)

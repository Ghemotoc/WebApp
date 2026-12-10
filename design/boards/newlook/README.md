# Website new look: boards (design reference)

This folder is a design reference, never app code. It holds the boards of the website new look,
approved by Robert on 4 Dec 2026, 19:39 UTC, copied unchanged from the canvas archive of
**Version 33** (`2026-12-04_newlook-boards-version-33_archive.tar.gz`, md5
`9125b50f13247138dba48788c1eac738`, in the project files under
`05_design/board-refresh/2026-12-04_newlook-kit/`). Bundle NEWLOOK-0 brought it in. Later
versions replace single boards: B01 and B01 at night come from **Version 35** (Follow story, approved
by Robert on 6 Dec 2026, 07:49 UTC; `out-project-v27-follow/`, NEWLOOK-5a). The date of birth boards H01d,
H01d at night, H01e, H16b, H17 and H17 at night, with `kit/ag.css`, come from **Version 40** (the
copy pass, approved by Robert on 10 Dec 2026; kit folder `2026-12-10_copy-pass/`, DOB-1b);
`canvas.json` keeps Version 33's pages, so their notes are in `NOTES.md` only.

- Canvas: https://claude.ai/artifact/G3XiCQMhuaBTvpkKVnGKN2 (Version 33)
- Builder handover doc: https://claude.ai/artifact/Gdg2wzYfxJ1TVhZbastvwJ

## What is here

| Path | What it is |
| --- | --- |
| `*.dc.html` | The 227 boards, one page per board, drawn at 1,440 px (boards ending `-Night` are the night copies) |
| `canvas.json` | The canvas pages, each board's place and its notes |
| `kit/` | `ag.css` and `look.css` (the styles the boards use, as built), the logos and the share picture |
| `avatars/` | The made-up members' pictures the boards show (`lia-b/` holds the avatar builder parts for J01b) |
| `NOTES.md` | The note beside every board: its address, its bundle, what changed and what it does |
| `CHECKSUMS.md5` | The md5 of every file copied from the archive (`md5sum -c CHECKSUMS.md5` checks them) |
| `support.js` | Our own small preview runtime (not from the archive): it fills each board's placeholders, shows the right day or night colours and makes the "Live in Play" controls work, as the canvas does |

Open any board in a browser straight from this folder: it finds `kit/`, `avatars/` and `support.js`
beside it. Each board loads `./support.js`; the canvas has its own runtime with the same name, which
is not in the repository, so this folder ships a small one that does the same few jobs. The fonts
come from Google Fonts, so a board needs the internet to show them.

## How to use it

- Never import `kit/ag.css`, `kit/look.css` or a kit class (`btn`, `h-1`, `kicker`, `box`) into the
  app. Rebuild each part with `src/styles/tokens.css`, Tailwind and `src/components/ui/`, using the
  token map on the handover doc's Rules tab.
- People, titles and numbers on the boards are made up; text in [brackets] is a placeholder.
- Lines about phones, tablets, bottom sheets or the tab bar describe the old responsive site: skip
  them. Phones and tablets see J33 and get the apps.
- Which source wins: Robert's words, then `docs/decisions.md` and the story, then the handover doc,
  then the board and its note, then the live site. A mismatch is built the way the decision says
  and written into `docs/board-fixes.md`.

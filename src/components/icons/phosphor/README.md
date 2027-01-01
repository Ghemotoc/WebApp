# Phosphor's icons

Unchanged copies of the icons we use from Phosphor, version 2.1.1 (`@phosphor-icons/core`), with its
license (MIT) in `LICENSE`. Robert chose Phosphor for the website and Android on 1 January 2027
(S1-E16-63). On iPhone and iPad, Apple's own symbols replace them (S1-E16-64).

`icon-sets.json` is the one list: each icon's name, the Phosphor file it comes from and the weights
that the website shows. The `…Drawings.ts` files are written from it. Never edit them.

## The three weights

- `regular`: lines, for an icon of 20 px or more.
- `bold`: thicker lines, for an icon under 20 px. The three dots and the handle are bold at every size.
- `fill`: only for "on" or "you are here", such as a liked story or the open tab, and for play and pause.

The size picks the weight by itself. `isFilled` asks for the filled one.

## To add an icon

1. Copy the files from the package: `assets/regular/house.svg`, `assets/bold/house-bold.svg`. Take them
   from npm, because a copy that passed through another program may have changed.
2. Add the icon to a set in `icon-sets.json`, with only the weights it is shown in. Each page downloads
   the whole set it uses, so keep `nav`, `basic` and `story` short: every page or the reader loads them.
3. Run `npm run icons:draw`, then `npm run apps:theme` for the apps.

An icon that only the apps draw goes to `../appOnlyIcons.tsx` instead, with the line
`// Phosphor: house` above it.

## When Phosphor has no icon that means the same

Ask DESIGN. Three drawings are ours or older today: the "wow" reaction, the stanza break and "No AI" on
About us. The list with the reasons is in `scripts/icons/phosphor-drawings.test.ts`, which fails when
a component draws an icon by hand.

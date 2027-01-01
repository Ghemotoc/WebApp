# Phosphor's icons

Every icon of Phosphor is ready to use, without copying a file. They come from the development package
`@phosphor-icons/core`, exactly version 2.1.1 (S1-E16-67), and its license (MIT) is in `LICENSE`.
Robert chose Phosphor for the website and Android on 1 January 2027 (S1-E16-63). On iPhone and iPad,
Apple's own symbols replace them (S1-E16-64).

Two lists say which icons we use, and nothing else from the package reaches a page or an app:

- `icon-sets.json`: each icon of the website, its name in Phosphor and the styles that the website shows.
- `app-only-icons.json`: each icon that only the apps show, with its one style.

The `…Drawings.ts` files are written from the first list. Never edit them.

## The style

DESIGN chose `regular`. Two others help it, and the commands refuse the rest (thin, light, duotone):

- `regular`: lines, for an icon of 20 px or more.
- `bold`: thicker lines, for an icon under 20 px. The three dots and the handle are bold at every size.
- `fill`: only for "on" or "you are here", such as a liked story or the open tab, and for play and pause.

The size picks the weight by itself. `isFilled` asks for the filled one.

## To add an icon

1. Find its name on phosphoricons.com, such as `house`.
2. Write it in a set of `icon-sets.json`, with only the styles it is shown in. Each page downloads the
   whole set it uses, so keep `nav`, `basic` and `story` short: every page or the reader loads them.
   An icon that only the apps show goes in `app-only-icons.json` instead.
3. Run `npm run icons:draw`, then `npm run apps:theme` for the apps. A name that Phosphor doesn't have
   stops the command.

## When Phosphor has no icon that means the same

Ask DESIGN. Three drawings are ours or older today: the "wow" reaction, the stanza break and "No AI" on
About us. The list with the reasons is in `scripts/icons/phosphor-drawings.test.ts`, which fails when
a component draws an icon by hand.

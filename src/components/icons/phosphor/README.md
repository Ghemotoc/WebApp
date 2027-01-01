# Phosphor's icons

Unchanged copies of the icons we use from Phosphor, version 2.1.1 (`@phosphor-icons/core`), with its
license (MIT) in `LICENSE`. Robert chose Phosphor for the website and Android on 1 January 2027
(S1-E16-63). On iPhone and iPad, Apple's own symbols replace them.

To add an icon:

1. Copy the file from the package, for example `assets/regular/house.svg`. A bold icon is another
   file, `assets/bold/house-bold.svg`.
2. In the icon file of the website, write `// Phosphor: house` on the line above the icon and copy the
   file's `<path>` elements, unchanged.
3. Run `npm run apps:theme`. It stops when the two differ.

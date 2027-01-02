/**
 * Draws the link pictures of the app's own pages and writes their list (S1-E18-65).
 *
 * Who runs it: a developer, after a page's title, line, button or example changed, or after the drawing
 * changed (then raise DRAWING_NUMBER in page-pictures.ts first). page-pictures.test.ts says when:
 *   npm run pictures:draw
 * What it calls: wantedPictures() for what each picture shows, and the drawing code of the Edge Function.
 * What it writes: public/link-previews/pages/*.png and server/page-pictures.json. A picture that is there
 * already is not drawn again. A picture that no page shows any more is deleted.
 * What can go wrong: a prompt or a word without a translation stops it before anything is written.
 */
import { existsSync, mkdirSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

import { brandFromFiles, startDrawing } from '../../supabase/functions/link-cards/node-drawing.ts';
import { pageCardTree } from '../../supabase/functions/link-cards/page-card.ts';
import { PICTURES_FOLDER, PICTURES_LIST, picturesList, wantedPictures } from './page-pictures.ts';
import { smallPng } from './small-png.ts';

/** Draws what is missing, writes the list and deletes what is left over. */
async function drawPagePictures(): Promise<void> {
  // Step 1: what every picture shows. Any missing text stops here.
  const pictures = wantedPictures();
  const files = new Set(pictures.map(({ file }) => file));
  mkdirSync(PICTURES_FOLDER, { recursive: true });
  // Step 2: draw the new ones. No picture shows the site's name, so the brand needs none.
  const draw = await startDrawing();
  const brand = brandFromFiles('');
  const missing = pictures.filter(({ file }) => !existsSync(join(PICTURES_FOLDER, file)));
  for (const { card, file } of missing) {
    writeFileSync(join(PICTURES_FOLDER, file), smallPng(await draw(pageCardTree(card, brand))));
  }
  // Step 3: the list for the pages' heads, and the files nobody shows any more.
  writeFileSync(PICTURES_LIST, `${JSON.stringify(picturesList(pictures), null, 2)}\n`);
  const old = readdirSync(PICTURES_FOLDER).filter(
    (file) => file.endsWith('.png') && !files.has(file),
  );
  for (const file of old) rmSync(join(PICTURES_FOLDER, file));
  console.log(`${missing.length} drawn, ${old.length} deleted, ${pictures.length} in the list.`);
}

await drawPagePictures();

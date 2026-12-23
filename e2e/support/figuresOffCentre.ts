/**
 * figuresOffCentre: how far the figures drawn in a filled badge sit from its middle, measured from
 * the pixels, because a count drawn by CSS has no text node to measure (Robert, 22 Dec 2026).
 * Who uses it: notifications.spec.ts. What it calls: Playwright only.
 */
import type { Locator } from '@playwright/test';

/**
 * Measures white figures on a coloured badge.
 *
 * @param badge - the badge, with white figures on a darker fill
 * @returns how far the figures' middle is from the badge's, in CSS pixels, across and down
 * Errors: throws when no white figure is found.
 */
export async function figuresOffCentre(badge: Locator): Promise<{ across: number; down: number }> {
  const box = await badge.boundingBox();
  if (box === null) throw new Error('The badge is not on the page.');
  const picture = (await badge.screenshot()).toString('base64');
  // Step 1: draw the screenshot in the browser, which can read its pixels.
  return badge.page().evaluate(
    async ({ source, width, height }) => {
      const image = new Image();
      image.src = `data:image/png;base64,${source}`;
      await image.decode();
      const canvas = document.createElement('canvas');
      canvas.width = image.width;
      canvas.height = image.height;
      const context = canvas.getContext('2d');
      if (context === null) throw new Error('No canvas.');
      context.drawImage(image, 0, 0);
      // Step 2: the first and last column and row with a near-white pixel, inside the round fill.
      const columns: number[] = [];
      const rows: number[] = [];
      const pixels = context.getImageData(0, 0, image.width, image.height).data;
      for (let y = 0; y < image.height; y += 1) {
        for (let x = 0; x < image.width; x += 1) {
          const isWhite = (pixels[(y * image.width + x) * 4 + 1] ?? 0) > 170;
          const middleX = image.width / 2;
          const isInside =
            Math.hypot(
              Math.max(0, Math.abs(x + 0.5 - middleX) - (middleX - image.height / 2)),
              y + 0.5 - image.height / 2,
            ) <
            image.height / 2 - image.height / 10;
          if (isWhite && isInside) {
            columns.push(x);
            rows.push(y);
          }
        }
      }
      if (columns.length === 0) throw new Error('No figure on the badge.');
      // Step 3: the middle of the figures against the middle of the picture, in CSS pixels.
      const across = (Math.min(...columns) + Math.max(...columns) + 1 - image.width) / 2;
      const down = (Math.min(...rows) + Math.max(...rows) + 1 - image.height) / 2;
      return { across: (across * width) / image.width, down: (down * height) / image.height };
    },
    { source: picture, width: box.width, height: box.height },
  );
}

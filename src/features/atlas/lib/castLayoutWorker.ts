/**
 * The background worker that places the relationship map's cast (story S1-E17-39). Finding a map
 * without crossings can take seconds on a phone; here it never holds up the page.
 *
 * Who starts it: makeCastLayout.ts. What it calls: castLayout.ts.
 */
import { layoutCast, type LayoutOrder } from './castLayout';

self.addEventListener('message', (event: MessageEvent<LayoutOrder>) => {
  self.postMessage(layoutCast(event.data));
});

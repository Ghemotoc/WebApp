/**
 * The grey placeholders the router shows while a page's code downloads on a first visit
 * (skeleton screens; Robert, 10 Dec 2026, 19:16 UTC: never an empty page or raw words while
 * something loads).
 *
 * Why here: React Router draws a route's HydrateFallback in the page's place while the page's code
 * is still on its way, inside AppLayout's top bar and footer. Each fallback is the page shape of
 * the pages it stands in for, so the grey blocks already sit where the content will appear.
 * Who uses it: src/app/router.tsx (HydrateFallback of the member and visitor routes; staff routes
 * keep their own until NEWLOOK-14).
 * What it calls: PagePlaceholder.
 */
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';

/** A title and two shelves of covers: most pages, from Home to a list of stories. */
export function PageFallback() {
  return <PagePlaceholder />;
}

/** A story page: the cover beside its title, blurb and buttons, then chapter rows (B01). */
export function StoryFallback() {
  return <PagePlaceholder shape="story" />;
}

/** A chapter in the reader: a title over a column of text (B02). */
export function ReaderFallback() {
  return <PagePlaceholder shape="reader" />;
}

/**
 * footerStoryPath: whether an address is a story's page or the reader, the pages whose footer
 * starts with the story statement (CALM-9s) instead of a page summary (FOOTER-SEO-1).
 *
 * It lives apart from footerPageKey on purpose: AppLayout needs this one answer on every page, in
 * the first download, while the table of rows loads only with the summary itself. Keeping the
 * summary's code off the reader also keeps the reader inside its script budget
 * (e2e/reader-performance.spec.ts).
 * Who uses it: AppLayout and footerPageKey. What it calls: pathWithoutPlace (src/lib/websitePlace.ts).
 */
import { pathWithoutPlace } from '@/lib/websitePlace';

/** A story's shared plan (/s/<story>/atlas/…) is a page of its own, not the story's. */
const sampleAtlasPath = /^\/s\/[^/]+\/atlas\//;

/**
 * Tells whether the footer on this address shows the story statement.
 *
 * @param pathname - the page's path, with or without a language in front ("/ro/s/the-fox")
 * @returns true for /s/<story>, /s/<story>/<chapter> and /s/<story>/<chapter>/<spot>
 */
export function isStoryStatementPath(pathname: string): boolean {
  const ownPath = pathWithoutPlace(pathname);
  return ownPath.startsWith('/s/') && !sampleAtlasPath.test(ownPath);
}

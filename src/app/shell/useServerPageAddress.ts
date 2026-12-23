/**
 * useServerPageAddress: keeps the page's canonical address right when the reader is moved to the
 * same page in another language (story S1-E14-19).
 *
 * Why it exists: the server writes the canonical link for the address that was asked for
 * (server/website-head.ts). A Romanian browser that asks for "/legal/privacy" is then sent to
 * "/ro/legal/privacy" inside the app, without a new request, so the link still named the English
 * page. The same happens on Discover, Help and every other page with one address per language.
 * How it knows the pages belong together: the server also lists the page's address in each language
 * (the hreflang links). Only those addresses count; on any other screen nothing changes.
 * Who calls it: AppLayout, once. What it calls: nothing but the document.
 */
import { useEffect } from 'react';
import { useLocation } from 'react-router';

/**
 * Reads the path of a link in the page's head.
 *
 * @param link - a canonical or hreflang link
 * @returns the path without an end slash ("/ro/legal/privacy"; "" for the home page)
 */
function pathOfLink(link: HTMLLinkElement): string {
  return withoutEndSlash(new URL(link.href, document.baseURI).pathname);
}

/**
 * Takes the slash off the end of a path, so "/legal/terms/" and "/legal/terms" are the same page.
 *
 * @param path - a path
 * @returns the path without it
 */
function withoutEndSlash(path: string): string {
  return path.replace(/\/$/, '');
}

/**
 * Watches the address; when it is one of the page's addresses in another language, the canonical
 * link and the shared address (og:url) take it.
 */
export function useServerPageAddress(): void {
  const { pathname } = useLocation();
  useEffect(() => {
    // Step 1: the canonical link the server wrote; a page without one has nothing to keep right.
    const canonical = document.head.querySelector<HTMLLinkElement>('link[rel="canonical"]');
    const here = withoutEndSlash(pathname);
    if (canonical === null || pathOfLink(canonical) === here) return;
    // Step 2: is this address the same page in another language?
    const languageLinks = document.head.querySelectorAll<HTMLLinkElement>(
      'link[rel="alternate"][hreflang]',
    );
    const samePage = [...languageLinks].find((link) => pathOfLink(link) === here);
    if (samePage === undefined) return;
    // Step 3: then both tags name it, exactly as the server spells it.
    canonical.href = samePage.href;
    document.head.querySelector('meta[property="og:url"]')?.setAttribute('content', samePage.href);
  }, [pathname]);
}

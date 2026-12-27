/**
 * The name of the site a classic's text came from, for the publisher's page of a downloaded file
 * (S1-E5-31, part 3; Laura, 27 Dec 2026: on paper nobody sees where a link goes, so a source title
 * alone doesn't say whose contributors the credit thanks).
 *
 * Who calls it: `creditOf()` in downloadClassic.ts, never for a source the file may not name.
 * What it calls: nothing. The addresses are the ones in the table `classic_download_sources`. The
 * names are the sites' own names, so they are the same in every language and are not translated.
 */

/** One site: its host, the start of the path where one host serves many projects, and its name. */
interface SourceSite {
  host: string;
  pathStart: string;
  name: string;
}

const SOURCE_SITES: SourceSite[] = [
  { host: 'wikisource.org', pathStart: '/', name: 'Wikisource' },
  { host: 'wikipedia.org', pathStart: '/', name: 'Wikipedia' },
  { host: 'standardebooks.org', pathStart: '/', name: 'Standard Ebooks' },
  { host: 'github.com', pathStart: '/suttacentral/', name: 'SuttaCentral' },
  { host: 'github.com', pathStart: '/cost-eltec', name: 'ELTeC' },
  { host: 'zeno.org', pathStart: '/', name: 'Zeno.org' },
  { host: 'runeberg.org', pathStart: '/', name: 'Project Runeberg' },
  { host: 'kalliope.org', pathStart: '/', name: 'Kalliope' },
  { host: 'wolnelektury.pl', pathStart: '/', name: 'Wolne Lektury' },
  { host: 'aozora.gr.jp', pathStart: '/', name: 'Aozora Bunko' },
  { host: 'ilibrary.ru', pathStart: '/', name: 'ilibrary.ru' },
  { host: 'archive.org', pathStart: '/', name: 'Internet Archive' },
  { host: 'ebible.org', pathStart: '/', name: 'eBible.org' },
  { host: 'raw.githubusercontent.com', pathStart: '/biblenlp/ebible', name: 'eBible.org' },
];

/**
 * The site's name for a source link.
 *
 * @param sourceUrl - the link of the source edition
 * @returns the name, the bare host for a site not on the list, or null for a broken link
 */
function siteNameOf(sourceUrl: string): string | null {
  // Step 1: a link that isn't a real address names no site.
  let address: URL;
  try {
    address = new URL(sourceUrl);
  } catch {
    return null;
  }
  // Step 2: the host itself or a subdomain ("ro.wikisource.org"), and the right part of the site.
  const path = address.pathname.toLowerCase();
  const site = SOURCE_SITES.find(
    ({ host, pathStart }) =>
      (address.hostname === host || address.hostname.endsWith(`.${host}`)) &&
      path.startsWith(pathStart),
  );
  return site?.name ?? address.hostname.replace(/^www\./, '');
}

/**
 * The title of the source edition with its site after it: "Les Orages de la mer, Wikisource".
 *
 * @param title - the source edition's title
 * @param sourceUrl - its link
 * @returns the title and the site, or the title alone when it names the site already
 */
export function sourceTitleWithSite(title: string, sourceUrl: string): string {
  const siteName = siteNameOf(sourceUrl);
  if (siteName === null || title.toLowerCase().includes(siteName.toLowerCase())) return title;
  return `${title}, ${siteName}`;
}

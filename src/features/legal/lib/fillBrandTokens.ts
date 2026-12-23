/**
 * Fills the brand tokens in a stored legal text from the brand config (story S1-E14-01).
 *
 * Why: names, addresses and the company are settings, not code (CLAUDE.md, decided 17 Oct 2026,
 * 12:47), so scripts/build-legal-migration.ts stores {{productName}} and friends instead of the
 * values. Renaming the product changes src/config/brand.ts, and every legal text follows.
 * Who calls it: LegalDocumentView, before parsing and showing a version; brandText.ts for CMS text
 * (withBrand for Markdown, withPlainBrand for words drawn as they are); server/legal-head.ts for the
 * plain words in a legal page's first HTML (S1-E14-10).
 */
// A relative path: server/legal-head.ts reads this file too, and the server knows no "@/".
import type { Brand } from '../../../config/brand';

/**
 * An email address as a Markdown link, so people can write straight from the page (S1-E14-02:
 * until the report form and Contact us exist, the contact points are email links).
 *
 * @param address - the address
 * @returns "[address](mailto:address)"
 */
const emailLink = (address: string) => `[${address}](mailto:${address})`;

/** One token, its value in Markdown text and, where that is a link, its plain value. */
interface TokenValue {
  token: string;
  value: (brand: Brand) => string;
  /** The words alone, for text that isn't Markdown (a button). Left out when value is plain. */
  plainValue?: (brand: Brand) => string;
}

/** Each token and the brand value it stands for. */
const tokenValues: TokenValue[] = [
  { token: '{{productName}}', value: (brand) => brand.productName },
  { token: '{{companyName}}', value: (brand) => brand.companyName },
  {
    token: '{{contactEmail}}',
    value: (brand) => emailLink(brand.contactEmail),
    plainValue: (brand) => brand.contactEmail,
  },
  {
    token: '{{supportEmail}}',
    value: (brand) => emailLink(brand.supportEmail),
    plainValue: (brand) => brand.supportEmail,
  },
  {
    token: '{{privacyEmail}}',
    value: (brand) => emailLink(brand.privacyEmail),
    plainValue: (brand) => brand.privacyEmail,
  },
  {
    token: '{{authoritiesEmail}}',
    value: (brand) => emailLink(brand.authoritiesEmail),
    plainValue: (brand) => brand.authoritiesEmail,
  },
  // Who runs the product and where to write by post, until the company takes over (GDPR art.
  // 13(1)(a), E-Commerce Directive art. 5; Robert, 30 Nov 2026).
  { token: '{{operatorName}}', value: (brand) => brand.operatorName },
  { token: '{{operatorAddress}}', value: (brand) => brand.operatorAddress },
  // The website's address as a link that reads as the plain domain (Accessibility statement).
  {
    token: '{{siteUrl}}',
    value: (brand) => `[${brand.siteDomain}](${brand.siteUrl})`,
    plainValue: (brand) => brand.siteDomain,
  },
];

/**
 * Replaces every brand token with its value.
 *
 * Email addresses become mailto links, so this is for Markdown text only; words drawn as they are
 * (a button, a title) use fillBrandTokensPlain().
 *
 * @param text - a stored title or body
 * @param brand - the brand config (src/config/brand.ts)
 * @returns the text people read; the {{afterTheInvitedTest}} marker is left for LegalMarkdown
 */
export function fillBrandTokens(text: string, brand: Brand): string {
  let filled = text;
  for (const { token, value } of tokenValues) {
    filled = filled.split(token).join(value(brand));
  }
  return filled;
}

/**
 * Replaces every brand token with its plain value: an address as its words alone, never a
 * Markdown link (ABOUT-5; Robert, 22 Dec 2026, 20:26 UTC: the About us email button showed the
 * link's brackets).
 *
 * @param text - stored words that are drawn as they are, such as a button's
 * @param brand - the brand config (src/config/brand.ts)
 * @returns the words people read
 */
export function fillBrandTokensPlain(text: string, brand: Brand): string {
  let filled = text;
  for (const { token, value, plainValue } of tokenValues) {
    filled = filled.split(token).join((plainValue ?? value)(brand));
  }
  return filled;
}

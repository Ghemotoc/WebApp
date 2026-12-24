/**
 * The one place the front end gets the product's name, website, email addresses and social handle.
 *
 * Story: S1-E1-01. Rule: names and domains are settings, not code (CLAUDE.md, decided 17 Oct 2026, 12:47).
 * "Ghemotoc" is a working name until the name and domain are bought, so renaming the product must be
 * a change to this file (or the VITE_BRAND_* variables) plus the locale files, nothing else.
 *
 * Where things come in from: VITE_BRAND_* environment variables, which Vite copies into the bundle at
 * build time (set them in .env.local or in Cloudflare Pages). When one is missing or empty, today's
 * value below is used (Robert, 17 Oct 2026: fall back to today's values).
 * Where things go: `brand` is read by src/lib/i18n.ts (so every translation can say {{productName}}),
 * by vite.config.ts (the page title in index.html) and by tests. Back-end code never imports this
 * file: it reads the `settings` table (S1-E1-02) or Edge Function secrets instead.
 *
 * The test scripts/find-hard-coded-brand-values.test.ts fails if any of these values is typed anywhere
 * else in src/, supabase/, public/, e2e/ or index.html.
 */

/**
 * The identifier of the iPhone and Android apps, the same in both stores. It is also the first part
 * of the addresses that open them, such as the one after an age check (S1-E16-21). The apps set it in
 * apps/kotlin/androidApp/build.gradle.kts and apps/kotlin/iosApp/Configuration/Config.xcconfig.
 */
export const appIdentifier = 'tech.ghemotoc.app';

/** Everything the interface may say about the product itself. */
export interface Brand {
  /** The product name shown to people, for example in the page title and the home heading. */
  productName: string;
  /** The website's domain without "https://", for example for links in emails. */
  siteDomain: string;
  /** The full website address, built from siteDomain. */
  siteUrl: string;
  /** Where people write to us about anything (legal pages, Contact us). */
  contactEmail: string;
  /** Where people ask for help with their account. */
  supportEmail: string;
  /**
   * Where people write about their personal data (privacy notice, S1-E14-01). The contact address
   * until the company exists (Robert, 17 Oct 2026, 19:43, Q16).
   */
  privacyEmail: string;
  /**
   * The single point of contact for authorities (DSA art. 11) and for terrorist content removal
   * orders (Regulation (EU) 2021/784, art. 15), shown on the contact page (S1-E14-02). The contact
   * address until the company exists (Robert, 17 Oct 2026, 19:43, Q16).
   */
  authoritiesEmail: string;
  /** The handle we use on social networks, with the leading "@". */
  socialHandle: string;
  /** The company behind the product, for the legal texts' {{companyName}} placeholder (S1-E1-03). */
  companyName: string;
  /** The company's own website; nothing links to it since 27 Nov 2026 (no company line). */
  companySiteUrl: string;
  /**
   * Who runs the product, for the legal texts' {{operatorName}} placeholder: the founder as a
   * private person until the company being set up takes over (Robert, 30 Nov 2026, LEGAL thread;
   * GDPR art. 13(1)(a), E-Commerce Directive art. 5). Changing it is a one-line change here.
   */
  operatorName: string;
  /** The operator's postal address, for the legal texts' {{operatorAddress}} placeholder. */
  operatorAddress: string;
  /**
   * The app's App Store and Google Play pages, for the footer's store badges (NEWLOOK-2; Robert,
   * 4 Dec 2026, 19:39 UTC). Empty until the apps are in the stores, and a badge shows only once its
   * link is set, so nothing points to a store page that doesn't exist yet.
   */
  appStoreUrl: string;
  googlePlayUrl: string;
}

/**
 * The VITE_BRAND_* variables this file understands. Any of them may be missing.
 * VITE_BRAND_PRIVACY_EMAIL (S1-E14-01) and VITE_BRAND_AUTHORITIES_EMAIL (S1-E14-02) are not yet
 * listed in .env.example: that file is covered by the repository's read-deny rule for .env files,
 * so a session can't edit it (both are on the by-hand lists of those pull requests).
 */
export interface BrandEnvironment {
  VITE_BRAND_NAME?: string;
  VITE_BRAND_SITE_DOMAIN?: string;
  VITE_BRAND_CONTACT_EMAIL?: string;
  VITE_BRAND_SUPPORT_EMAIL?: string;
  VITE_BRAND_PRIVACY_EMAIL?: string;
  VITE_BRAND_AUTHORITIES_EMAIL?: string;
  VITE_BRAND_SOCIAL_HANDLE?: string;
  VITE_BRAND_COMPANY_NAME?: string;
  VITE_BRAND_COMPANY_SITE_URL?: string;
  VITE_BRAND_OPERATOR_NAME?: string;
  VITE_BRAND_OPERATOR_ADDRESS?: string;
  VITE_BRAND_APP_STORE_URL?: string;
  VITE_BRAND_GOOGLE_PLAY_URL?: string;
}

/**
 * Today's values, used whenever a variable is not set.
 * Sources: working name "ghemotoc" (decided 16 Oct 2026), written lower case everywhere it shows,
 * running sentences too, even at the start of one (Robert, 20 Nov 2026 and 23 Nov 2026); the site ghemotoc.tech, with ghemotoc.com
 * forwarding to it (Robert bought both, 23 Nov 2026; it replaces the working site of 17 Oct 2026,
 * 12:50); the contact and support address hello@ghemotoc.tech (Robert, 24 Nov 2026, 09:12 UTC; it replaces
 * hello@themagiccoffin.com of 17 Oct 2026, 12:50); the privacy address is the same inbox until the company exists
 * (decided 17 Oct 2026, 19:43, Q16), and so is the authorities' address; social handle @writeonghemotoc,
 * display name ghemotoc, on every network that allows the rename; each profile's own address is in
 * src/config/socialProfiles.ts (Robert, 19 Dec 2026, BRAND-HANDLE-1; replaces @ghemotoc, architecture.md, section 1.2);
 * the company name fills the legal texts' {{companyName}} placeholder only: the "An app by …" line
 * was taken out of the site, the emails, the staff pages and the certificates (Robert, 27 Nov 2026;
 * the company will probably be renamed, so its name here changes with it); the operator is the
 * founder by name, with the founder's postal address, until the company takes over (Robert, 30 Nov 2026;
 * TODO: the street or box line is still to come from Robert, LEGAL thread).
 */
export const brandDefaults: Readonly<Omit<Brand, 'siteUrl'>> = {
  productName: 'ghemotoc',
  siteDomain: 'ghemotoc.tech',
  contactEmail: 'hello@ghemotoc.tech',
  supportEmail: 'hello@ghemotoc.tech',
  privacyEmail: 'hello@ghemotoc.tech',
  authoritiesEmail: 'hello@ghemotoc.tech',
  socialHandle: '@writeonghemotoc',
  companyName: 'The Magic Coffin',
  companySiteUrl: 'https://themagiccoffin.com',
  operatorName: 'Robert Marian Stănescu',
  operatorAddress: 'Skogängsvägen 9b Lgh 1117 16349 Spånga, Stockholm, Sweden',
  // No store pages yet: the apps arrive by March 2027 (Robert, 1 Dec 2026).
  appStoreUrl: '',
  googlePlayUrl: '',
};

/**
 * Returns the variable's value without surrounding spaces, or the fallback when it is missing or blank.
 *
 * @param value - the raw environment value, possibly undefined
 * @param fallback - today's value to use instead
 * @returns the value to use
 */
function valueOrDefault(value: string | undefined, fallback: string): string {
  const trimmedValue = value?.trim() ?? '';
  return trimmedValue === '' ? fallback : trimmedValue;
}

/**
 * Builds the brand from environment variables, falling back to today's values one by one.
 *
 * @param environment - usually `import.meta.env`; undefined when called from Node (vite.config.ts
 *   passes the result of Vite's loadEnv instead)
 * @returns the complete brand; it never throws, because every value has a default
 */
export function readBrand(environment: BrandEnvironment | undefined): Brand {
  // Outside Vite there are no variables at all; an empty set means every value takes its default.
  const variables: BrandEnvironment = environment ?? {};
  // Each value: the variable if it is set, otherwise today's value.
  const siteDomain = valueOrDefault(variables.VITE_BRAND_SITE_DOMAIN, brandDefaults.siteDomain);

  return {
    productName: valueOrDefault(variables.VITE_BRAND_NAME, brandDefaults.productName),
    siteDomain,
    // The site is always served over HTTPS (Cloudflare Pages), so the address is built, not configured.
    siteUrl: `https://${siteDomain}`,
    contactEmail: valueOrDefault(variables.VITE_BRAND_CONTACT_EMAIL, brandDefaults.contactEmail),
    supportEmail: valueOrDefault(variables.VITE_BRAND_SUPPORT_EMAIL, brandDefaults.supportEmail),
    privacyEmail: valueOrDefault(variables.VITE_BRAND_PRIVACY_EMAIL, brandDefaults.privacyEmail),
    authoritiesEmail: valueOrDefault(
      variables.VITE_BRAND_AUTHORITIES_EMAIL,
      brandDefaults.authoritiesEmail,
    ),
    socialHandle: valueOrDefault(variables.VITE_BRAND_SOCIAL_HANDLE, brandDefaults.socialHandle),
    companyName: valueOrDefault(variables.VITE_BRAND_COMPANY_NAME, brandDefaults.companyName),
    companySiteUrl: valueOrDefault(
      variables.VITE_BRAND_COMPANY_SITE_URL,
      brandDefaults.companySiteUrl,
    ),
    operatorName: valueOrDefault(variables.VITE_BRAND_OPERATOR_NAME, brandDefaults.operatorName),
    operatorAddress: valueOrDefault(
      variables.VITE_BRAND_OPERATOR_ADDRESS,
      brandDefaults.operatorAddress,
    ),
    appStoreUrl: valueOrDefault(variables.VITE_BRAND_APP_STORE_URL, brandDefaults.appStoreUrl),
    googlePlayUrl: valueOrDefault(
      variables.VITE_BRAND_GOOGLE_PLAY_URL,
      brandDefaults.googlePlayUrl,
    ),
  };
}

/**
 * The brand the running app uses. `import.meta.env` is filled in by Vite in the browser and in tests;
 * outside Vite (plain Node) it is undefined and readBrand falls back to today's values.
 */
export const brand: Brand = readBrand(import.meta.env as BrandEnvironment | undefined);

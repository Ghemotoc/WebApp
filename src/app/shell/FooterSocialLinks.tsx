/**
 * FooterSocialLinks: the row of official social profiles under the site's words in the footer
 * (SOCIAL-FOOT-1, boards J36-FooterSocial and J36-FooterSocial-Night, canvas V158).
 *
 * Rules from the board:
 * - exactly four links: TikTok, Instagram, YouTube, X (order left to the GROWTH thread by Robert,
 *   19 Dec 2026, 12:06 UTC). The addresses come from src/config/footerSocialProfiles.ts, the
 *   first four of the brand's one list (src/config/socialProfiles.ts, which also feeds the home
 *   page's sameAs data, SEO-SAMEAS-1), never typed here;
 * - each is a plain link that opens a new tab, rel "me noopener" (rel=me tells the networks the
 *   profile and the site belong together). No embeds, widgets or scripts (CLAUDE.md rule 7);
 * - the network's own one-colour glyph (SocialGlyph), 20 px in a 36 px target, 4 px apart, white;
 *   a 12% white fill on hover; the 2 px white focus ring for the keyboard only;
 * - no heading or eyebrow above the row; it wraps at narrow widths and never scrolls.
 * Who uses it: Footer. What it calls: footerSocialProfiles, SocialGlyph and i18next for the names.
 */
import { useTranslation } from 'react-i18next';

import { SocialGlyph } from '@/components/icons/SocialGlyph';
import { brand } from '@/config/brand';
import { footerSocialProfiles } from '@/config/footerSocialProfiles';

/**
 * Renders the row, or nothing when no address is set. The Footer loads it lazily, so its code and
 * the four profiles stay out of the page's first download (bundle budget, check-bundle-size.ts).
 *
 * @returns the list of links
 */
export default function FooterSocialLinks() {
  const { t } = useTranslation();
  if (footerSocialProfiles.length === 0) return null;
  return (
    // The ring is white with a halo in the band's colour, so it shows on the dark footer
    // (the page's own ring is Revolver by day, which the band would hide).
    <ul className="mt-4 mb-0 flex list-none flex-wrap gap-1 p-0 [--focus-halo:var(--footer-band)] [--focus-ring:var(--on-footer)]">
      {footerSocialProfiles.map((link) => (
        <li key={link.network}>
          <a
            href={link.url}
            target="_blank"
            rel="me noopener"
            aria-label={t('shell.footer.socialLink', {
              productName: brand.productName,
              network: link.name,
            })}
            className="inline-flex size-9 items-center justify-center rounded-field text-on-footer hover:bg-on-footer/12"
          >
            <SocialGlyph network={link.network} />
          </a>
        </li>
      ))}
    </ul>
  );
}

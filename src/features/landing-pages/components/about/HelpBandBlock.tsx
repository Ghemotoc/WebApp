/**
 * HelpBandBlock: "Made by a small team, shaped by members" on the About us page (ABOUT-3, board
 * v5.8; Robert, 19 Dec 2026, 15:25 UTC: the product doesn't make money yet, help goes to the contact
 * email). The dark band of the new look (the footer's Revolver, black at night) with white text
 * only (Robert, 27 Nov 2026: text on a dark background is pure white): who makes it, why help
 * counts, four ways to help on faint white cards, each with a 32 px white icon, and a button that
 * writes to the contact address: white with the band's own dark as its words (ABOUT-5, board v6).
 * The address comes from the brand settings (src/config/brand.ts), never from the page's words;
 * the button's words name it through the {{contactEmail}} token.
 * Who draws it: AboutBlockView. What it calls: paragraphsOf(), parseIconTiles() and AboutIcon.
 */
import { AboutIcon } from '@/components/icons/AboutIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { brand } from '@/config/brand';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { paragraphsOf, parseIconTiles } from '../../lib/aboutLines';
import { wordsOf } from '../../lib/blocks';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

/**
 * Renders the section.
 *
 * @returns the section
 */
export function HelpBandBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const { t } = useLandingPageTranslation();
  const words = (field: string) => wordsOf(block, language, field);
  const buttonLabel = words('button_label');
  return (
    <section className="genre-band flex flex-col gap-10 rounded-card bg-footer-band p-6 sm:p-16">
      <div className="flex flex-col gap-4">
        <h2 className="m-0 type-h2 lg:type-title">{words('heading')}</h2>
        {paragraphsOf(words('body')).map((paragraph) => (
          <p key={paragraph} className="m-0 type-long">
            {paragraph}
          </p>
        ))}
      </div>
      <ul aria-label={t('about.waysLabel')} className="m-0 grid list-none gap-4 p-0 lg:grid-cols-2">
        {parseIconTiles(words('ways')).map((way) => (
          <li key={way.title} className="flex items-start gap-5 rounded-card bg-white/8 p-6">
            <AboutIcon name={way.icon} size={32} className="shrink-0" />
            <div className="flex flex-col gap-2">
              <h3 className="m-0 type-heading">{way.title}</h3>
              <p className="m-0 type-long">{way.words}</p>
            </div>
          </li>
        ))}
      </ul>
      {buttonLabel !== '' && (
        <a
          href={`mailto:${brand.contactEmail}`}
          className={buttonClassName(
            { variant: 'onFooter', size: 'hero' },
            // One line on phones too: full width, and on the narrowest ones smaller words without
            // the icon, because the address can't wrap (S1-E11-86). type-meta brings the band's white, so the
            // color and the weight are set again beside it.
            'w-full bg-on-footer px-3 whitespace-nowrap text-footer-band max-[389px]:type-meta max-[389px]:font-semibold max-[389px]:text-footer-band sm:w-fit sm:px-6',
          )}
        >
          <AboutIcon name="mail" size={20} className="shrink-0 max-[389px]:hidden" />
          {buttonLabel}
        </a>
      )}
    </section>
  );
}

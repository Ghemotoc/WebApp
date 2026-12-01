/**
 * HeroPreview: a live preview of the home page hero as the admin types (story S1-E11-06
 * criterion 4: "the hero text in the website's fonts and colours, text only").
 *
 * It uses the same HeadlineLines as the page, so the two colours land as they will on the
 * website. It isn't a heading, so the staff page keeps its own outline; the buttons are shown as
 * text, not links. Who uses it: HomePageEditor.
 */
import { useTranslation } from 'react-i18next';

import type { HomePageContent } from '@/schemas/websiteContent';

import { withBrand } from '../../lib/brandText';
import { HeadlineLines } from '../HeadlineLines';
import { languageAttributes } from '@/lib/text-direction';

/** What the preview needs. */
interface HeroPreviewProps {
  page: HomePageContent;
  language: string;
}

/**
 * Renders the preview.
 *
 * @returns the preview panel
 */
export function HeroPreview({ page, language }: HeroPreviewProps) {
  const { t } = useTranslation('websiteAdmin');
  return (
    <figure className="m-0 flex flex-col gap-2">
      <figcaption className="type-body font-semibold text-ink">{t('home.preview')}</figcaption>
      <div
        {...languageAttributes(language)}
        className="flex flex-col gap-4 rounded-card border border-border bg-paper p-6"
      >
        <p className="m-0 eyebrow">{withBrand(page.eyebrow)}</p>
        <p className="m-0 type-title break-words text-ink-heading lg:type-display">
          <HeadlineLines
            first={withBrand(page.headlineFirst)}
            second={withBrand(page.headlineSecond)}
          />
        </p>
        <p className="m-0 type-long leading-[1.6] text-ink-muted">{withBrand(page.lede)}</p>
        <p className="m-0 flex flex-wrap gap-2 type-body font-semibold">
          <span className="rounded-full bg-primary px-4 py-2 text-on-primary">
            {withBrand(page.primaryButton)}
          </span>
          <span className="rounded-full border border-control-border px-4 py-2 text-ink-heading">
            {withBrand(page.secondaryButton)}
          </span>
        </p>
        <ul className="m-0 flex list-none flex-wrap gap-x-4 gap-y-1 p-0 type-body text-ink">
          {page.points.map((point, index) => (
            <li key={String(index)}>{withBrand(point)}</li>
          ))}
        </ul>
      </div>
    </figure>
  );
}

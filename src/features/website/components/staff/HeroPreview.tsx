/**
 * HeroPreview: a live preview of the home page hero as the admin types (story S1-E11-06
 * criterion 4: "the hero text in the website's fonts and colours, text only"); since NEWLOOK-3b
 * the landing's hero of board A02: the small line, the two-colour title, the line under it, the
 * two buttons and the note under them.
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
        {page.eyebrow.trim() !== '' && <p className="m-0 eyebrow">{withBrand(page.eyebrow)}</p>}
        <p className="headline-with-accent m-0 type-title break-words text-ink-heading lg:type-display">
          <HeadlineLines
            first={withBrand(page.headlineFirst)}
            second={withBrand(page.headlineSecond)}
          />
        </p>
        <p className="m-0 type-lead text-ink">{withBrand(page.lede)}</p>
        <p className="m-0 flex flex-wrap gap-2 type-body font-semibold">
          <span className="rounded-field bg-primary px-4 py-2 text-on-primary">
            {withBrand(page.primaryButton)}
          </span>
          <span className="rounded-field border border-control-border px-4 py-2 text-ink-heading">
            {withBrand(page.secondaryButton)}
          </span>
        </p>
        {page.heroNote.trim() !== '' && (
          <p className="m-0 type-meta text-ink-muted">{withBrand(page.heroNote)}</p>
        )}
      </div>
    </figure>
  );
}

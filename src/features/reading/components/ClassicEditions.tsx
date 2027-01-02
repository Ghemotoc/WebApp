/**
 * ClassicEditions: "Editions" on a classic's page, under its chapters: each language the book can be
 * read in, with its translator (S1-E20-13, boards B26 and R8-StoryPage; approved by Robert,
 * 31 Dec 2026).
 *
 * The language on screen says "Reading now"; every other one is a row that opens that edition. The
 * library holds one edition of a book in each language, so each language is one row.
 * Who uses it: StoryMainColumn, for a classic. What it calls: LinkRows, and useRememberLanguage, so
 * the book opens in the picked language next time.
 */
import { LinkRows, type LinkRow } from '@/components/ui/LinkRows';
import { languageOwnName } from '@/lib/language-names';
import { languageAttributes } from '@/lib/text-direction';

import type { StoryEdition } from '../api/editions';
import { useRememberLanguage } from '../hooks/useRememberLanguage';
import { useEditionsTranslation } from '../registerEditionsTranslations';
import { useStoryPageTranslation } from '../registerStoryPageTranslations';

/**
 * Renders the section.
 *
 * @param props.editions - the book's editions, the original first
 * @returns the section, or nothing for a book in one language
 */
export function ClassicEditions({ editions }: { editions: StoryEdition[] }) {
  const { t } = useEditionsTranslation();
  const { t: pageText } = useStoryPageTranslation();
  const remember = useRememberLanguage(editions);
  if (editions.length < 2) return null;

  /** The small line under the language: who translated it, or that it is the original. */
  function lineOf(edition: StoryEdition): string | undefined {
    if (edition.isOriginal) return t('original');
    if (edition.translatorName === null) return undefined;
    return t('translatedBy', { name: edition.translatorName });
  }

  const rows: LinkRow[] = editions.map((edition) => ({
    to: `/s/${edition.slug}`,
    label: (
      <span {...languageAttributes(edition.languageCode)}>
        {languageOwnName(edition.languageCode)}
      </span>
    ),
    line: lineOf(edition),
    openNow: edition.isCurrent ? pageText('editions.readingNow') : undefined,
    onPress: () => remember(edition.languageCode),
  }));
  return (
    <section aria-labelledby="classic-editions-heading" className="grid content-start gap-2">
      <h2 id="classic-editions-heading" className="m-0 type-heading text-ink-heading">
        {pageText('editions.heading')}
      </h2>
      <LinkRows rows={rows} />
    </section>
  );
}

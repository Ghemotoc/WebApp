/**
 * AtlasWordsCard: the yellow Words card under the Story Atlas sections on every page but At a
 * glance (NEWLOOK-8a; boards E22 to E34, the kit's .edtoday.atwords).
 *
 * "WORDS", the words written in big type, "of 40,000 · 79% of the target", a bar, then
 * "15 chapters out · 1 draft". The numbers are real text and the bar is a picture with its own
 * words (role img), so nothing depends on the bar alone. Numbers use the interface language's
 * separators (DoD: locale-aware numbers). Nothing shows until the plan has loaded.
 * Who uses it: AtlasFrame. What it calls: useStoryPlan (the same cached plan At a glance reads)
 * and lib/planProgress.ts.
 */
import { useStoryPlan } from '../hooks/useStoryPlan';
import { percentOfTarget } from '../lib/planProgress';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Renders the card.
 *
 * @param props.slug - the story open now
 * @returns the card, or nothing while the plan loads or if it can't be read
 */
export function AtlasWordsCard({ slug }: { slug: string }) {
  const { t, i18n } = useAtlasTranslation();
  const { page } = useStoryPlan(slug);
  if (page === undefined || page === null) return null;
  const numbers = new Intl.NumberFormat(i18n.language);
  const { wordsWritten, chapterCount, publishedCount } = page.chapters;
  const percent = percentOfTarget(wordsWritten, page.plan.wordTarget);
  const notYetOut = chapterCount - publishedCount;
  const chaptersLine = [
    t('home.chaptersOut', { count: publishedCount }),
    ...(notYetOut > 0 ? [t('chapters.drafts', { count: notYetOut })] : []),
  ].join(' · ');
  return (
    <section
      aria-labelledby="atlas-words-card-heading"
      className="flex min-w-0 flex-col rounded-card bg-card-yellow p-5 text-on-card"
    >
      <h2 id="atlas-words-card-heading" className="m-0 eyebrow text-on-card">
        {t('wordsCard.heading')}
      </h2>
      <p className="m-0 mt-1 type-title text-on-card">{numbers.format(wordsWritten)}</p>
      <p className="m-0 type-body text-on-card">
        {t('wordsCard.target', { target: numbers.format(page.plan.wordTarget), percent })}
      </p>
      <span
        role="img"
        aria-label={t('wordsCard.meter', { percent })}
        className="mt-3 mb-2 block h-2 overflow-hidden rounded-cover bg-on-card/15"
      >
        <span className="block h-full bg-on-card" style={{ width: `${percent}%` }} />
      </span>
      <p className="m-0 type-meta text-on-card">{chaptersLine}</p>
    </section>
  );
}

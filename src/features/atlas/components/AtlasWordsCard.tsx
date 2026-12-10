/**
 * AtlasWordsCard: the yellow Words card under the Story Atlas sections (NEWLOOK-8a; boards E22 to
 * E34, the kit's .edtoday.atwords), on every page but a novel's At a glance.
 *
 * "WORDS", the words written in big type, "of 40,000 · 79% of the target", a bar, then
 * "15 chapters out · 1 draft". A target counted in poems or lines says so instead (NEWLOOK-8a-2,
 * board E38): "POEMS", "8", "of 30 · 27% of the target", "6 out · 1 draft · 1 scheduled", and a
 * book of poems keeps the card on At a glance too, as E38 draws it. The numbers are real text and
 * the bar is a picture with its own words (role img), so nothing depends on the bar alone.
 * Desktop only (from 1024 px). Numbers use the interface language's separators (DoD: locale-aware numbers). Nothing shows
 * until the plan has loaded.
 * Who uses it: AtlasFrame. What it calls: useStoryPlan (the same cached plan At a glance reads)
 * and lib/planProgress.ts.
 */
import type { StoryPlanPage } from '../api/storyPlans';
import { useStoryPlan } from '../hooks/useStoryPlan';
import { percentOfTarget, writtenInUnit } from '../lib/planProgress';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** The card's kicker for each unit. */
const headingKeys = {
  words: 'wordsCard.heading',
  poems: 'wordsCard.headingPoems',
  lines: 'wordsCard.headingLines',
} as const;

/**
 * The line under the bar: "15 chapters out · 1 draft", or for a book of poems
 * "6 out · 1 draft · 1 scheduled" (board E38).
 *
 * @param page - the plan
 * @param t - the Atlas translator
 * @returns the line
 */
function chaptersLineOf(page: StoryPlanPage, t: ReturnType<typeof useAtlasTranslation>['t']) {
  const { chapterCount, publishedCount, draftCount, scheduledCount } = page.chapters;
  if (page.story.categorySlug === 'poetry') {
    return [
      t('poetry.out', { count: publishedCount }),
      ...(draftCount > 0 ? [t('poetry.drafts', { count: draftCount })] : []),
      ...(scheduledCount > 0 ? [t('poetry.scheduled', { count: scheduledCount })] : []),
    ].join(' · ');
  }
  const notYetOut = chapterCount - publishedCount;
  return [
    t('home.chaptersOut', { count: publishedCount }),
    ...(notYetOut > 0 ? [t('chapters.drafts', { count: notYetOut })] : []),
  ].join(' · ');
}

/**
 * Renders the card.
 *
 * @param props.slug - the story open now
 * @param props.isOnGlance - true on At a glance, where only a book of poems shows the card
 * @returns the card, or nothing while the plan loads or if it can't be read
 */
export function AtlasWordsCard({ slug, isOnGlance }: { slug: string; isOnGlance: boolean }) {
  const { t, i18n } = useAtlasTranslation();
  const { page } = useStoryPlan(slug);
  if (page === undefined || page === null) return null;
  // A novel's At a glance shows its words in the hero (board E21); a book of poems keeps the
  // card there too (board E38).
  if (isOnGlance && page.story.categorySlug !== 'poetry') return null;
  const numbers = new Intl.NumberFormat(i18n.language);
  const unit = page.plan.targetUnit;
  const written = writtenInUnit(unit, {
    words: page.chapters.wordsWritten,
    lines: page.chapters.linesWritten,
    poems: page.chapters.chapterCount,
  });
  const percent = percentOfTarget(written, page.plan.wordTarget);
  return (
    <section
      aria-labelledby="atlas-words-card-heading"
      className="hidden min-w-0 flex-col rounded-card bg-card-yellow p-5 text-on-card min-[1024px]:flex"
    >
      <h2 id="atlas-words-card-heading" className="m-0 eyebrow text-on-card">
        {t(headingKeys[unit])}
      </h2>
      <p className="m-0 mt-1 type-title text-on-card">{numbers.format(written)}</p>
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
      <p className="m-0 type-meta text-on-card">{chaptersLineOf(page, t)}</p>
    </section>
  );
}

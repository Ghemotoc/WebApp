/**
 * GuideExerciseNote: on the new-story screen, the exercise of the guide the writer came from
 * (story GUIDES-2; board A13 "Start a draft ... with the exercise at the top").
 *
 * It shows when the address carries ?guide=<address> (GuideTryIt's "Start a draft", or the same
 * address remembered through sign-up for a visitor's "Join to try it"), so the exercise stays in
 * sight while the writer names the story. An address that isn't a live guide shows nothing.
 * Who shows it: NewStoryPage, beside PromptNote. What it calls: useGuide, which reads
 * that one guide in the interface language (S1-E5-42), and CmsMarkdown, which draws the words as
 * the guide's steps do. A challenge's limit and rules stand under them (S1-E11-126).
 */
import { useSearchParams } from 'react-router';

import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

import { useGuide } from '../hooks/useGuide';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { ChallengeRules } from './GuideChallengeParts';

/** A guide's address: the same pattern as every CMS entry key. */
const guideKeyPattern = /^[a-z0-9][a-z0-9-]{0,59}$/;

/**
 * Renders the note.
 *
 * @returns the exercise under its title, or nothing
 */
export function GuideExerciseNote() {
  const { t } = useGuidesTranslation();
  const [searchParams] = useSearchParams();
  // Step 1: the address from the link, checked before it is used; no read without one.
  const guideKey = searchParams.get('guide') ?? '';
  const isWanted = guideKeyPattern.test(guideKey);
  const { guide } = useGuide(guideKey, { enabled: isWanted });
  // Step 2: only a live guide has an exercise to show.
  if (guide === undefined) return null;
  const { title, text, limit, rules = [] } = guide.content.tryIt;
  return (
    <div
      {...languageAttributes(guide.languageCode)}
      className="flex max-w-[640px] flex-col gap-2 rounded-card bg-tint p-4"
    >
      <h2 className="m-0 type-long font-semibold text-ink-heading">{withBrand(title)}</h2>
      <p className="m-0 type-meta text-ink-muted">
        {t('guides.exerciseFrom', { title: withBrand(guide.content.title) })}
      </p>
      {/* The words with their lists, paragraphs, links and italics. */}
      <CmsMarkdown markdown={text} language={guide.languageCode} isArticle />
      {limit && <p className="m-0 type-body font-semibold text-ink-heading">{withBrand(limit)}</p>}
      {rules.length > 0 && <ChallengeRules rules={rules} language={guide.languageCode} />}
    </div>
  );
}

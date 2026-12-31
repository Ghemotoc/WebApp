/**
 * GuideExerciseNote: on the new-story screen, the exercise of the guide the writer came from
 * (story GUIDES-2; board A13 "Start a draft ... with the exercise at the top").
 *
 * It shows when the address carries ?guide=<address> (GuideTryIt's "Start a draft", or the same
 * address remembered through sign-up for a visitor's "Join to try it"), so the exercise stays in
 * sight while the writer names the story. An address that isn't a live guide shows nothing.
 * Who shows it: NewStoryPage, beside PromptNote. What it calls: useGuide, which reads
 * that one guide in the interface language (S1-E5-42), and CmsMarkdown, which draws the words as
 * the guide's steps do.
 */
import { useSearchParams } from 'react-router';

import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

import { useGuide } from '../hooks/useGuide';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/** A guide's address: the same pattern as every CMS entry key. */
const guideKeyPattern = /^[a-z0-9][a-z0-9-]{0,59}$/;

/**
 * Renders the note.
 *
 * @returns the exercise under a small label, or nothing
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
  return (
    <div
      {...languageAttributes(guide.languageCode)}
      className="flex max-w-[640px] flex-col gap-2 rounded-card bg-tint p-4"
    >
      <p className="eyebrow m-0">
        {t('guides.exerciseFrom', { title: withBrand(guide.content.title) })}
      </p>
      <p className="m-0 font-semibold type-long text-ink-heading">
        {withBrand(guide.content.tryIt.title)}
      </p>
      {/* The words with their lists, paragraphs, links and italics. */}
      <CmsMarkdown markdown={guide.content.tryIt.text} language={guide.languageCode} isArticle />
    </div>
  );
}

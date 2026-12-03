/**
 * GuideExerciseNote: on the new-story screen, the exercise of the guide the writer came from
 * (story GUIDES-2; board A13 "Start a draft ... with the exercise at the top").
 *
 * It shows when the address carries ?guide=<address> (GuideTryIt's "Start a draft", or the same
 * address remembered through sign-up for a visitor's "Join to try it"), so the exercise stays in
 * sight while the writer names the story. An address that isn't a live guide shows nothing.
 * Who shows it: NewStoryPage, beside PromptNote. What it calls: useWebsiteContent('guide') in the
 * interface language.
 */
import { useSearchParams } from 'react-router';

import { useWebsiteContent } from '@/features/website/hooks/useWebsiteContent';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';
import { guideContentSchema } from '@/schemas/guides';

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
  const { entries } = useWebsiteContent('guide', guideContentSchema, { enabled: isWanted });
  // Step 2: only a live guide has an exercise to show.
  const guide = isWanted ? entries.find((entry) => entry.entryKey === guideKey) : undefined;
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
      <p className="m-0 type-long break-words text-ink">{withBrand(guide.content.tryIt.text)}</p>
    </div>
  );
}

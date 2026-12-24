/**
 * FirstStoryGuides: "Guides for a first story" on the empty Write page (board D04, NEWLOOK-7a;
 * user story 5.4; GUIDES-6).
 *
 * The section head (the 28/34 heading with "Writing guides" at its right, a link to the Guides
 * home) and three guide cards in a row (GuideCardGrid: the page icon, the title and "Start ·
 * 5 min"). The cards are the writing guides staff picked for the Write page in Staff › Website ›
 * Guides ("Also show on: Write page"; the three Start guides). While the guides load nothing
 * shows; with no guide picked the section is left out, so an empty heading never sits on the page.
 * Who shows it: WriteEmptyState. What it calls: useGuides, pickedGuides, GuideCardGrid and
 * WebsiteLink (the addresses carry the visitor's country and language).
 */

import { buttonClassName } from '@/components/ui/buttonStyles';
import { GuideCardGrid } from '@/features/guides/components/GuideCard';
import { useGuides } from '@/features/guides/hooks/useGuides';
import { useStopHint } from '@/features/tips/hooks/useStopHint';
import { pickedGuides } from '@/features/guides/lib/arrangeGuides';
import { guidesHomePath } from '@/features/guides/lib/guideAddresses';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';

import { useYourWritingTranslation } from '../registerYourWritingTranslations';

/** How many guides the Write page lists (board D04 draws three). */
const writePageGuides = 3;

/**
 * Renders the guides.
 *
 * @returns the section, or nothing while the guides load or when none is picked
 */
export function FirstStoryGuides() {
  const { t } = useYourWritingTranslation();
  const state = useGuides();
  // Opening a guide from here ends the Write page's hint for new members (board A16, H7).
  const stopHint = useStopHint('write_guides');
  // Step 1: the picks for the Write page, and each area's name for the cards' meta line.
  const guides = pickedGuides(state.guides, 'write', writePageGuides);
  const areaTitles = new Map(state.areas.map((area) => [area.entryKey, area.content.title]));
  // Step 2: nothing while the reads are out, nor when staff picked none.
  const isLoaded = state.isLoaded || state.readFailed;
  if (!isLoaded || guides.length === 0) return null;
  return (
    <section
      aria-labelledby="write-empty-guides"
      className="flex flex-col gap-4"
      onClickCapture={(event) => {
        if (event.target instanceof Element && event.target.closest('a') !== null) stopHint();
      }}
    >
      <div className="flex flex-wrap items-baseline justify-between gap-4">
        <h2 id="write-empty-guides" className="m-0 type-h2 text-ink-heading">
          {t('yourWriting:firstStory.guides.heading')}
        </h2>
        <WebsiteLink to={guidesHomePath} className={buttonClassName({ variant: 'text' }, 'h-auto')}>
          {t('yourWriting:firstStory.guides.all')}
        </WebsiteLink>
      </div>
      <GuideCardGrid guides={guides} columns={3} areaTitles={areaTitles} />
    </section>
  );
}

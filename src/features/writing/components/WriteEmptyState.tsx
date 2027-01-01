/**
 * WriteEmptyState: the Write page of a member with no story yet, as board D04 draws it
 * (NEWLOOK-7a; user story 5.4).
 *
 * Two columns from 1200 px (the main column and a 400 px side column, like Home and the Writers'
 * hub), one column below:
 * - the page top: "Nothing written yet" in display type, the lead line, then
 *   New story (the page's one raspberry button), Plan before you write (the Story Atlas) and Join
 *   a class (the class code page), each with its line icon, then the small links to the writing
 *   prompts and the Writers' hub (WriteIdeaLinks, S1-E21-01);
 * - the draft from the home page's small editor, while there is one (KeptSketchCard, KEEPIT-1);
 * - the big empty box: a pen, "The first story starts with one chapter" and why;
 * - "Guides for a first story" with a "Writing guides" link, three guide cards (FirstStoryGuides);
 * - the page's advert (slot write position 1; staff turn it off or book it in Sponsors);
 * - the side column: "Three steps to a first reader", numbered in small rounded squares.
 * No reader numbers, followers graph or tables before the first chapter is out (board D04).
 * Who shows it: YourWritingPage, when the signed-in member has no live story. What it calls:
 * ActionIcon, buttonClassName, FirstStoryGuides, FirstReaderSteps, KeptSketchCard and PageAdSlot.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';

import { useYourWritingTranslation } from '../registerYourWritingTranslations';
import { FirstReaderSteps } from './FirstReaderSteps';
import { KeptSketchCard } from './KeptSketchCard';
import { FirstStoryGuides } from './FirstStoryGuides';
import { WriteIdeaLinks } from './WriteIdeaLinks';

/**
 * The page top: title, lead and the three ways in. No kicker: "Write" only repeated the menu
 * (EYEBROWS-1; Robert, 14 Dec 2026, 09:17 UTC: no eyebrows unless they add something valuable).
 */
function EmptyPageTop() {
  const { t } = useYourWritingTranslation();
  return (
    <header className="flex flex-col items-start gap-3">
      <h1 id="write-heading" className="m-0 type-display text-ink-heading">
        {t('yourWriting:firstStory.title')}
      </h1>
      <p className="m-0 type-lead text-ink">{t('yourWriting:firstStory.lead')}</p>
      <div className="mt-1 flex flex-wrap items-center gap-3">
        <Link to="/write/new" className={buttonClassName({ variant: 'primary' })}>
          <ActionIcon name="plus" size={20} />
          {t('yourWriting:firstStory.newStory')}
        </Link>
        <Link to="/plan" className={buttonClassName({ variant: 'secondary' })}>
          <ActionIcon name="map" size={20} />
          {t('yourWriting:firstStory.plan')}
        </Link>
        <Link to="/class" className={buttonClassName({ variant: 'secondary' })}>
          <ActionIcon name="school" size={20} />
          {t('yourWriting:firstStory.joinClass')}
        </Link>
      </div>
      <WriteIdeaLinks />
    </header>
  );
}

/** The big empty box: why the page is empty and what comes first. */
function FirstChapterBox() {
  const { t } = useYourWritingTranslation();
  return (
    <div className="flex flex-col items-center gap-2 rounded-card bg-surface px-8 py-12 text-center">
      <ActionIcon name="write" size={32} aria-hidden="true" className="text-ink-heading" />
      <p className="m-0 type-heading text-ink-heading">{t('yourWriting:firstStory.box.title')}</p>
      <p className="m-0 max-w-[52ch] type-body">{t('yourWriting:firstStory.box.line')}</p>
    </div>
  );
}

/**
 * Renders the empty Write page.
 *
 * @returns the main column and the side column
 */
export function WriteEmptyState() {
  return (
    <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      <div className="flex min-w-0 flex-col gap-10">
        <EmptyPageTop />
        <KeptSketchCard />
        <FirstChapterBox />
        <FirstStoryGuides />
        <PageAdSlot pageKey="write" position={1} className="w-full" />
      </div>
      <FirstReaderSteps />
    </div>
  );
}

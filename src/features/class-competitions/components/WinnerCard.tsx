/**
 * WinnerCard: what the class sees once a competition's results are published (bundle
 * CLASS-POINTS, part 2; story S1-E8-15 criteria 11 and 13).
 *
 * What it shows (board G03, BOOKS-8): "Winner · Autumn short story contest", the winning story's
 * title, "by" the Winner's pen name and "Read the chapter"; the Readers' choice pen names under
 * it; no other name, score or number. An entrant
 * also reads their own result. Below the 8th grade there is no Winner, so it says the results
 * are out and every entrant is a Contestant. The teacher gets the links to the results and to
 * the certificates, which open with this competition's results filled in (S1-E8-17).
 * The new look (NEWLOOK-10, kit .clwin): the yellow card with the cover-card ink, the award icon
 * before "Winner · Autumn short story contest", the title in the 24 px heading and "Read the
 * chapter" as a small quiet button. The board's 96 px cover waits until class_competitions()
 * sends the winning story's cover (docs/board-fixes.md).
 * Who shows it: ClassLatestWinner. What it calls: ActionIcon, buttonClassName.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';

import type { WinnerCardData } from '../api/classCompetitions';
import { useClassCompetitionsTranslation } from '../registerClassCompetitionsTranslations';

/** What the card needs. */
export interface WinnerCardProps {
  card: WinnerCardData;
  /** The class's address, for the teacher's links. */
  slug: string;
  isTeacher: boolean;
}

/**
 * The winning story, the Winner's pen name and the way to the chapter.
 *
 * @returns the lines, or the "every entrant is a Contestant" line when there is no Winner
 */
function WinnerLines({ card }: { card: WinnerCardData }) {
  const { t } = useClassCompetitionsTranslation();
  if (card.winner === null) return <p className="m-0 type-body">{t('winner.noWinner')}</p>;
  const chapter = card.winningChapter;
  if (chapter === null) {
    return <h3 className="m-0 mt-1 type-heading text-on-card">{card.winner}</h3>;
  }
  const address = `/s/${chapter.storySlug}/${chapter.chapterCode}`;
  return (
    <>
      <h3 className="m-0 mt-1 type-heading break-words text-on-card">
        <Link to={address} className="text-on-card no-underline hover:underline">
          {chapter.storyTitle}
        </Link>
      </h3>
      <p className="m-0 type-body">{t('winner.by', { name: card.winner })}</p>
      <Link
        to={address}
        className={buttonClassName({ variant: 'secondary', size: 'small' }, 'mt-3 w-fit')}
      >
        {t('winner.readChapter')}
      </Link>
    </>
  );
}

/**
 * The viewer's own result, when they entered.
 *
 * @returns the lines, or nothing
 */
function MyResult({ card }: { card: WinnerCardData }) {
  const { t } = useClassCompetitionsTranslation();
  if (card.myResult === null) return null;
  return (
    <div className="mt-2 flex flex-col gap-1 border-t border-on-card/20 pt-3">
      <p className="m-0 font-semibold">
        {t('winner.myResult', { result: t(`results.${card.myResult}`) })}
      </p>
      {card.isMyReadersChoice && <p className="m-0 type-body">{t('winner.myReadersChoice')}</p>}
    </div>
  );
}

/**
 * Renders the card.
 *
 * @param props - the card's data, the class's address and whether the viewer is the teacher
 * @returns the section
 */
export function WinnerCard({ card, slug, isTeacher }: WinnerCardProps) {
  const { t } = useClassCompetitionsTranslation();
  const state = card.winner === null ? t('winner.noWinnerEyebrow') : t('winner.eyebrow');
  return (
    <section
      aria-label={t('winner.regionLabel', { state, name: card.name })}
      className="flex flex-col rounded-card bg-card-yellow p-6 text-on-card"
    >
      {/* The award icon, then "Winner · Autumn short story contest" (kit .clwk, board G03). */}
      <p className="m-0 flex items-center gap-2 type-meta font-semibold">
        <ActionIcon name="award" />
        {t('winner.stateLine', { state, name: card.name })}
      </p>
      <WinnerLines card={card} />
      {card.readersChoice.length > 0 && (
        <p className="m-0 mt-2 type-body">
          <span className="font-semibold">{t('winner.readersChoice')}</span>{' '}
          {card.readersChoice.join(', ')}
        </p>
      )}
      <MyResult card={card} />
      {isTeacher && (
        <div className="mt-2 flex flex-wrap gap-x-4 gap-y-2">
          <Link
            to={`/spaces/${slug}/competition/${card.id}/results`}
            className="font-semibold text-on-card underline underline-offset-3"
          >
            {t('winner.seeResults')}
          </Link>
          <Link
            to={`/spaces/${slug}/certificates?competition=${card.id}`}
            className="font-semibold text-on-card underline underline-offset-3"
          >
            {t('winner.issueCertificates')}
          </Link>
        </div>
      )}
    </section>
  );
}

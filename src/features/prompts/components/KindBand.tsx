/**
 * KindBand: the box with five prompts of one kind on /prompts: stories, poems or plays (S1-E11-129).
 *
 * Wider windows show the heading and the cards in one grid, the heading in the first place. Under
 * 600 px the whole box folds into a row, and so does each prompt. One icon for each kind shows at
 * once which box is for whom (S1-E20-25, chosen by DESIGN on 1 Jan 2027).
 * Who shows it: PromptLibraryPage. What it calls: PromptTile, PhoneFold and PhosphorIcon.
 */
import { Link } from 'react-router';

import { PhosphorIcon } from '@/components/icons/PhosphorIcon';
import { promptsDrawings } from '@/components/icons/phosphor/promptsDrawings';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { PhoneFold } from '@/components/ui/PhoneFold';
import { useIsPhoneWidth } from '@/components/ui/useIsPhoneWidth';
import { kindHeading, promptListPath, type WritingKind } from '@/lib/promptLibrary';
import { cn } from '@/lib/utils';

import type { LibraryPrompt } from '../api/promptLibrary';
import { usePromptsLinks } from '../hooks/usePromptsLinks';
import { kindTints } from '../lib/kindTints';
import { usePromptsSay, usePromptsTranslation } from '../registerPromptsTranslations';

import { PromptTile } from './PromptTile';

/** What the band needs. */
interface KindBandProps {
  kind: WritingKind;
  prompts: LibraryPrompt[];
  /** On a phone, whether the box starts open; the first one does. */
  startsOpen: boolean;
}

/**
 * The icon of a kind of writing, on a white tile. It says nothing to a screen reader, because the
 * heading says it.
 *
 * @returns the tile
 */
function KindPicture({ kind }: { kind: WritingKind }) {
  return (
    <span className="grid size-9 flex-none place-items-center rounded-field bg-surface-inner text-ink min-[600px]:size-14">
      <PhosphorIcon drawing={promptsDrawings[kind]} size={24} />
    </span>
  );
}

/**
 * "See more", the way to the kind's own page.
 *
 * @returns the link
 */
function SeeMoreLink({ kind }: { kind: WritingKind }) {
  const { t } = usePromptsTranslation();
  const say = usePromptsSay();
  const linkTo = usePromptsLinks();
  return (
    <Link
      to={linkTo(promptListPath(kind))}
      // Raspberry in every box by day (DESIGN, 1 Jan 2027); a link's own color turns dark in two.
      className={buttonClassName({ variant: 'text' }, 'text-accent hover:text-accent')}
    >
      <span>
        {t('band.more')}
        <span className="sr-only">: {kindHeading(say, kind)}</span>
      </span>
    </Link>
  );
}

/**
 * Renders the band.
 *
 * @returns the box
 */
export function KindBand({ kind, prompts, startsOpen }: KindBandProps) {
  const { t } = usePromptsTranslation();
  const isPhone = useIsPhoneWidth();
  const heading = kindHeading(usePromptsSay(), kind);
  const tiles = prompts.map((prompt) => (
    <li key={prompt.prompt_id} className="min-w-0">
      <PromptTile prompt={prompt} level={3} />
    </li>
  ));
  if (isPhone) {
    return (
      <PhoneFold
        level={2}
        heading={heading}
        picture={<KindPicture kind={kind} />}
        startsOpen={startsOpen}
        className={cn('rounded-card px-4 py-1', kindTints[kind])}
      >
        <ul className="m-0 grid list-none grid-cols-[minmax(0,1fr)] gap-2 p-0">{tiles}</ul>
        <div className="py-2">
          <SeeMoreLink kind={kind} />
        </div>
      </PhoneFold>
    );
  }
  return (
    <section
      aria-labelledby={`prompts-${kind}`}
      className={cn('grid grid-cols-2 gap-4 rounded-card p-10 lg:grid-cols-3', kindTints[kind])}
    >
      <div className="col-span-full min-w-0 lg:col-span-1 lg:pt-6 lg:pr-4">
        <KindPicture kind={kind} />
        <h2
          id={`prompts-${kind}`}
          className="m-0 mt-3 type-title wrap-break-word text-on-card"
        >
          {heading}
        </h2>
        {/* What people search for besides "Poem ideas" (SEO, 31 Dec 2026). */}
        {kind === 'poem' && <p className="m-0 mt-3 type-long text-on-card">{t('band.poemsLine')}</p>}
        <div className="mt-2">
          <SeeMoreLink kind={kind} />
        </div>
      </div>
      {/* The list keeps its own places in the box's grid. */}
      <ul className="contents">{tiles}</ul>
    </section>
  );
}

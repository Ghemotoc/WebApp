/**
 * PublicCast: the characters a writer shares (story S1-E17-33; redrawn as board E35 in user
 * stories bundle 6, story 6.16).
 *
 * The count line ("8 characters, up to chapter 14" once the reader has a place), then two
 * columns of cards (NEWLOOK-8b). Each card is a link to the character's public page: the 72 px
 * face (the picture once it passed its check, rule 19, else the initials circle), the name in
 * bold, the role and one line (the writer's one-line summary, else what they do). A name without
 * spaces breaks inside its card. The cards keep the cast's order: main characters first.
 * Who uses it: PublicPlanView. What it calls: lib/castGroups.ts, useStoryLibraryState (the
 * reader's place), CharacterFace, PlanGuardPill (the preview's marks) and ReaderSeriesLabel
 * (PREMIUM-2d).
 */
import { Link } from 'react-router';

import { useStoryLibraryState } from '@/features/library/hooks/useStoryLibraryState';

import type { StoryCharacter } from '../api/characters';
import type { PublicPlan } from '../api/publicPlan';
import { groupCast } from '../lib/castGroups';
import { withoutLinkBrackets } from '../lib/crossLinks';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CharacterFace } from './CharacterFace';
import { PlanGuardPill } from './PlanGuardPill';
import { ReaderSeriesLabel } from './ReaderSeriesLabel';

/** A card's line: the one-line summary, else what they do, else nothing (the role is above). */
function cardLineOf(character: StoryCharacter): string {
  const summary = (character.sheet.summary ?? '').trim();
  if (summary !== '') return withoutLinkBrackets(summary);
  return withoutLinkBrackets((character.sheet.occupation ?? '').trim());
}

/** "8 characters", or "8 characters, up to chapter 14" once the reader has a place. */
function useCountLine(slug: string, count: number): string {
  const { t } = useAtlasTranslation();
  const { state } = useStoryLibraryState(slug);
  const reached = state?.place?.kindPlace.kindNumber ?? null;
  if (reached === null) return t('publicPlan.cast.count', { count });
  return t('publicPlan.cast.countReached', { count, number: reached });
}

/** One card: the face, the name and the line, the whole card a link to the character. */
function CastCard({
  plan,
  base,
  character,
}: {
  plan: PublicPlan;
  base: string;
  character: StoryCharacter;
}) {
  const { t } = useAtlasTranslation();
  const line = cardLineOf(character);
  return (
    <li className="flex min-w-0 flex-col gap-2">
      <Link
        to={`${base}/characters/${character.id}`}
        className="flex h-full min-w-0 items-center gap-4 rounded-card border border-border bg-surface px-4 py-4 text-ink no-underline hover:bg-tint"
      >
        <CharacterFace id={character.id} name={character.name} character={character} size="card" />
        <span className="flex min-w-0 flex-col">
          <b
            className="type-label font-semibold break-words text-ink-heading"
            data-testid="atlas-public-character-name"
          >
            {character.name}
          </b>
          <span className="type-meta text-ink-muted">{t(`characters.role.${character.role}`)}</span>
          {line !== '' && <span className="mt-1 type-body break-words text-ink">{line}</span>}
          <ReaderSeriesLabel series={plan.series} fromSeries={character.fromSeries} />
        </span>
      </Link>
      <PlanGuardPill guard={plan.itemGuards[character.id]} />
    </li>
  );
}

/**
 * Renders the lead line and the cards.
 *
 * @param props.plan - the public plan
 * @param props.base - the base address of the readers' (or the preview's) pages
 * @returns the cards, or a plain line when nobody is shown
 */
export function PublicCast({ plan, base }: { plan: PublicPlan; base: string }) {
  const { t } = useAtlasTranslation();
  // The role groups, flattened: main characters first, each group in name order.
  const characters = groupCast(plan.cast.characters, '').flatMap((group) => group.characters);
  const countLine = useCountLine(plan.storySlug, characters.length);
  if (characters.length === 0)
    return <p className="m-0 text-ink-muted">{t('publicPlan.cast.none')}</p>;
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <p className="m-0 type-meta text-ink-muted">{countLine}</p>
      <ul className="m-0 grid list-none grid-cols-1 gap-3 p-0 sm:grid-cols-2">
        {characters.map((character) => (
          <CastCard key={character.id} plan={plan} base={base} character={character} />
        ))}
      </ul>
    </div>
  );
}

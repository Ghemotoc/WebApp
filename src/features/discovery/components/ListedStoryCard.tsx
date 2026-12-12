/**
 * ListedStoryCard: one story in a shelf or a See all grid (stories S1-E5-01, S1-E5-09).
 *
 * It is the shared StoryCard (the drawn or automatic cover with the full title, the title as text
 * and a meta line) with the writer's name, the chapter count and an Ongoing or Completed pill.
 * The cover is chosen by the list (designsForRow()), so two neighbours never share an automatic
 * design (S1-E3-13). An uploaded cover shows through StoryCoverArt once it passes its check
 * (S1-E10-05). Beside the status pill sits the writer's gold rank pill (IDEAS-3a), when the
 * database sends one: never for a classic, a writer who blocked the reader or a private profile.
 * An "In the app only" pill shows when the writer chose it and the switch for it is on (GAPS-15;
 * Q4, 16 Oct 2026: the label shows wherever stories appear on the website).
 * A story in several languages gets small language tags ("EN", "RO · original"), and a
 * translated classic "Translated by <name>" after the author (TRANSLATE-1b; board TrCards). A
 * story in one language gets no tag (Robert, 16 Nov 2026).
 * Who uses it: DiscoverShelf and StoryGrid.
 */
import type { ReactNode } from 'react';

import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import { InfoPill } from '@/components/ui/InfoPill';
import { StoryCard } from '@/components/ui/StoryCard';
import { RankChip } from '@/features/forums/components/RankChip';
import { StoryCoverArt } from '@/features/pictures/components/StoryCoverArt';

import { languageOwnName } from '@/lib/language-names';
import { coverWriterName } from '@/lib/coverWriterName';

import type { ListedStory } from '../api/storyLists';
import { translatorCredit } from '../lib/readCardLines';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/**
 * The language tags of a story in several languages: the code in capitals, "· original" on the
 * language it was written in, and the language's name for screen readers.
 *
 * @returns the tags, or nothing for a story in one language
 */
function LanguageTags({ languages }: { languages: ListedStory['languages'] }) {
  const { t } = useDiscoveryTranslation();
  if (languages.length < 2) return null;
  return (
    <>
      {languages.map((language) => {
        const code = language.code.slice(0, 2).toUpperCase();
        return (
          <InfoPill key={language.code} tone="neutral">
            <span className="sr-only">{languageOwnName(language.code)} </span>
            <span aria-hidden="true">
              {language.isOriginal ? t('card.languageOriginal', { code }) : code}
            </span>
            {language.isOriginal && <span className="sr-only">{t('card.originalHidden')}</span>}
          </InfoPill>
        );
      })}
    </>
  );
}

/** Which pills a card shows: every one, only the language tags, or none. */
export type ListedCardPills = 'every' | 'languages' | 'none';

/**
 * The status, app-only, rank and language pills (the cards on pages not yet redrawn).
 *
 * @param props.story - the story
 * @returns the pills
 */
function EveryPill({ story }: { story: ListedStory }) {
  const { t } = useDiscoveryTranslation();
  return (
    <span className="flex flex-wrap gap-2">
      {/* Robert, 6 Nov 2026: only "Ongoing" shows as a pill; "Completed" is a filter. */}
      {story.completionStatus === 'ongoing' && (
        <InfoPill tone="sage">{t('status.ongoing', { ns: 'writing' })}</InfoPill>
      )}
      {story.appOnly && <InfoPill tone="plum">{t('card.appOnly')}</InfoPill>}
      {story.writer.rank !== null && <RankChip rank={story.writer.rank} />}
      <LanguageTags languages={story.languages} />
    </span>
  );
}

/**
 * The pills for the set asked for, or nothing, so a card without pills keeps no empty space.
 *
 * @param pillSet - which pills
 * @param story - the story
 * @returns the pills, or undefined
 */
function pillsFor(pillSet: ListedCardPills, story: ListedStory): ReactNode {
  if (pillSet === 'every') return <EveryPill story={story} />;
  // The list pages keep the writer's rank pill (IDEAS-3a, a decision that wins over board A05)
  // and the language tags of a story in two or more languages; with neither, no pill row at all.
  const hasRank = story.writer.rank !== null;
  const hasLanguages = story.languages.length >= 2;
  if (!hasRank && !hasLanguages) return undefined;
  return (
    <span className="flex flex-wrap gap-2">
      {story.writer.rank !== null && <RankChip rank={story.writer.rank} />}
      {hasLanguages && <LanguageTags languages={story.languages} />}
    </span>
  );
}

/**
 * Renders the card.
 *
 * @param props.story - the story
 * @param props.cover - the cover this list gives it
 * @param props.metaLine - the line under the title when the row wants its own (the follows row's
 *   "poppyverse · 2 hours ago", CALM-7c); the writer and the chapter count otherwise
 * @param props.secondLine - a second line under it (board A04: "New chapter 22 · 5 hours ago")
 * @param props.pillSet - 'every' (the default), 'languages' for the list pages (board A05) or
 *   'none' for the Read page's rows (board A04)
 * @param props.rank - the place on a ranked list, drawn before the title (board A05)
 * @returns the card, one link to the story page
 */
export function ListedStoryCard(props: {
  story: ListedStory;
  cover: DrawnCoverChoice;
  metaLine?: string;
  secondLine?: ReactNode;
  pillSet?: ListedCardPills;
  rank?: number;
}) {
  const { story, cover } = props;
  const { t } = useDiscoveryTranslation();
  // Canvas V92: the writer is drawn on the cover; under it only the facts ("12 chapters", with
  // "Translated by …" first for a translation).
  const facts = [translatorCredit(story, t), t('card.chapters', { count: story.chapterCount })];
  const defaultMeta = facts.filter((fact) => fact !== '').join(' · ');
  // Boards A04 and A05 draw no pills (NEWLOOK-4): Read's rows turn them off and the list pages
  // keep only the language tags, the one fact the card has no words for.
  const pillSet = props.pillSet ?? 'every';
  return (
    <StoryCard
      title={story.title}
      writer={coverWriterName(story.writer)}
      language={story.languageCode}
      metaLine={props.metaLine ?? defaultMeta}
      secondLine={props.secondLine}
      cover={cover}
      href={`/s/${story.slug}`}
      wrapCover={(drawn) => <StoryCoverArt story={story} drawn={drawn} className="w-full" />}
      rank={props.rank}
      pill={pillsFor(pillSet, story)}
    />
  );
}

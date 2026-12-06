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

import type { ListedStory } from '../api/storyLists';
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

/**
 * Renders the card.
 *
 * @param props.story - the story
 * @param props.cover - the cover this list gives it
 * @param props.metaLine - the line under the title when the row wants its own (the follows row's
 *   "poppyverse · 2 hours ago", CALM-7c); the writer and the chapter count otherwise
 * @param props.secondLine - a second line under it (board A04: "New chapter 22 · 5 hours ago")
 * @param props.withPills - false for the Read page's rows, whose cards carry no pills (board A04)
 * @returns the card, one link to the story page
 */
export function ListedStoryCard(props: {
  story: ListedStory;
  cover: DrawnCoverChoice;
  metaLine?: string;
  secondLine?: ReactNode;
  withPills?: boolean;
}) {
  const { story, cover } = props;
  const { t } = useDiscoveryTranslation();
  // "Ion Creangă · Translated by Ana Vlad": only a translated classic has a second credit.
  const writerLine =
    story.translatorName === null
      ? story.writer.displayName
      : t('card.writerAndTranslator', {
          writer: story.writer.displayName,
          translator: story.translatorName,
        });
  // Board A04's shelf cards carry no pills (NEWLOOK-4): the Read page's rows turn them off.
  const withPills = props.withPills ?? true;
  return (
    <StoryCard
      title={story.title}
      language={story.languageCode}
      metaLine={props.metaLine ?? t('card.meta', { writer: writerLine, count: story.chapterCount })}
      secondLine={props.secondLine}
      cover={cover}
      href={`/s/${story.slug}`}
      wrapCover={(drawn) => <StoryCoverArt story={story} drawn={drawn} className="w-full" />}
      pill={
        withPills ? (
          <span className="flex flex-wrap gap-2">
            {/* Robert, 6 Nov 2026: only "Ongoing" shows as a pill; "Completed" is a filter. */}
            {story.completionStatus === 'ongoing' && (
              <InfoPill tone="sage">{t('status.ongoing', { ns: 'writing' })}</InfoPill>
            )}
            {story.appOnly && <InfoPill tone="plum">{t('card.appOnly')}</InfoPill>}
            {story.writer.rank !== null && <RankChip rank={story.writer.rank} />}
            <LanguageTags languages={story.languages} />
          </span>
        ) : undefined
      }
    />
  );
}

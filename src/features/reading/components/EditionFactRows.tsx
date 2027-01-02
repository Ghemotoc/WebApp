/**
 * EditionFactRows: what a story in several languages adds to the box of facts on its page: the
 * language it was written in, who translated it and, where the license row doesn't say it, on
 * what ground a classic may be shown (TRANSLATE-1b and 1d; in the one box since S1-E20-13, board
 * R8-StoryPage; approved by Robert, 31 Dec 2026).
 *
 * The language on screen stands in the box's own "Language" row and the other languages in the
 * page's header (AlsoInLine), so neither is repeated here.
 * Who uses it: StoryLabels. What it calls: creditNamesPublicDomain (lib/classicCredit.ts).
 */
import { languageOwnName } from '@/lib/language-names';
import { languageAttributes } from '@/lib/text-direction';

import type { EditionFacts, TranslationRights } from '../api/editions';
import type { StoryPageData } from '../api/storyPage';
import { creditNamesPublicDomain } from '../lib/classicCredit';
import { useEditionsTranslation } from '../registerEditionsTranslations';

import { FactRow } from './FactRow';

/**
 * Why a classic may be shown (TRANSLATE-1d): the original is in the public domain; a translation
 * says what staff recorded for it ("A translation has its own copyright"). A member's story has no
 * such row: its writer keeps the rights.
 *
 * @param facts - the edition facts of the story on screen
 * @returns the key under "about.rightsValues" in the editions texts, or null for no row
 */
function rightsKey(facts: EditionFacts): TranslationRights | null {
  if (!facts.isClassic) return null;
  return facts.isOriginal ? 'public_domain' : facts.translationRights;
}

/**
 * The rights, only when they add something to the license rows (ClassicCredit). Those already name
 * a translation's open license and, for two of the three sources, say that the text is in the
 * public domain (S1-E5-44).
 *
 * @param story - the story on screen
 * @param facts - its edition facts
 * @returns the key of the words, or null when there is nothing new to say
 */
function newRightsKey(
  story: StoryPageData,
  facts: EditionFacts,
): Exclude<TranslationRights, 'open_licence'> | null {
  const rights = rightsKey(facts);
  if (rights === null || rights === 'open_licence') return null;
  const sourceUrl = story.writer.classicAuthor?.sourceUrl ?? null;
  return rights === 'public_domain' && creditNamesPublicDomain(sourceUrl) ? null : rights;
}

/**
 * Renders the rows.
 *
 * @param props.story - the story the page shows
 * @returns the rows, or nothing for a story in one language
 */
export function EditionFactRows({ story }: { story: StoryPageData }) {
  const { t } = useEditionsTranslation();
  const facts = story.edition;
  if (story.editions.length < 2 || facts === null) return null;
  const rights = newRightsKey(story, facts);
  return (
    <>
      {/* The original's own language is the box's "Language" row. */}
      {!facts.isOriginal && (
        <FactRow label={t('about.originalLanguage')}>
          <span {...languageAttributes(facts.originalLanguage)}>
            {languageOwnName(facts.originalLanguage)}
          </span>
        </FactRow>
      )}
      {!facts.isOriginal && facts.translatorName !== null && (
        <FactRow label={t('about.translator')}>{facts.translatorName}</FactRow>
      )}
      {rights !== null && (
        <FactRow label={t('about.rights')}>{t(`about.rightsValues.${rights}`)}</FactRow>
      )}
    </>
  );
}

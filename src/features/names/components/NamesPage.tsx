/**
 * NamesPage: /character-names, the character name generator, and /character-names/<language>, the
 * page of one language, and the same two for last names, /character-last-names (S1-E3-34) (S1-E3-28; the drawings Robert approved on 31 Dec 2026, 23:37 UTC).
 *
 * From the top: the title beside a card with a random name, "Help me pick", ten names, then every
 * language (main page), every letter (our ten languages) or the whole list (the others), three
 * tips, the way to Story Atlas, the questions and the last band. The database picks the names;
 * nothing a visitor looks at is kept.
 * Who calls it: NamesRoute. What it calls: useNamesPage → character_names_page().
 */
import { PageContainer } from '@/components/ui/PageContainer';
import { namesLanguageWords, namesMainWords, type NamesKind } from '@/lib/characterNames';

import type { NamesPageData } from '../api/characterNames';
import { useNamesPage } from '../hooks/useCharacterNames';
import { useKindWords } from '../hooks/useKindWords';
import { useNamesKind } from '../hooks/useNamesKind';
import { useNamesTranslation } from '../registerNamesTranslations';

import { HelpMePick } from './HelpMePick';
import { LetterLinks } from './LetterLinks';
import { NameCard } from './NameCard';
import { NameQuestions } from './NameQuestions';
import { ListPageLinks, NameRows } from './NameRows';
import { NamesByLanguage, underTheNamesClass } from './NamesByLanguage';
import { NamesClosing } from './NamesClosing';
import { PageState } from '@/app/shell/PageState';
import { NameTips } from './NameTips';
import { PhoneFold } from '@/components/ui/PhoneFold';
import { TenNames } from './TenNames';

/**
 * The search words of the page.
 *
 * @param page - the page
 * @param kind - first or last names
 * @param language - the page's language
 * @returns the title, the description and the heading
 */
function headWordsOf(page: NamesPageData, kind: NamesKind, language: string) {
  const hasMeanings = page.has_meanings;
  if (page.language === null) {
    return namesMainWords(language, { kind, languageCount: page.language_count, hasMeanings });
  }
  return namesLanguageWords(language, page.language, {
    kind,
    letter: '',
    page: 1,
    isWorthListing: false,
    hasMeanings,
  });
}

/**
 * The title and one line, beside the card with a random name.
 *
 * @returns the page's header
 */
function NamesHero({ page }: { page: NamesPageData }) {
  const { i18n } = useNamesTranslation();
  const head = headWordsOf(page, useNamesKind(), i18n.language);
  return (
    <header className="grid grid-cols-[minmax(0,1fr)] gap-5 rounded-card bg-card-pink px-4 py-6 sm:gap-8 sm:p-10 lg:grid-cols-2 lg:gap-14 lg:p-16">
      <title>{head.title}</title>
      <div className="flex min-w-0 flex-col gap-4 self-center">
        <h1 className="m-0 type-title text-on-card wrap-break-word sm:type-display-2">
          {head.heading}
        </h1>
        <p className="m-0 type-lead text-on-card">{head.description}</p>
      </div>
      <NameCard first={page.card} language={page.language} />
    </header>
  );
}

/**
 * What stands under the ten names: the languages on the main page, the letters of a language with
 * a page for each, or the whole list of any other language.
 *
 * @returns the part that fits the page
 */
function UnderTheNames({ page }: { page: NamesPageData }) {
  const { t } = useNamesTranslation();
  const { lettersTitle } = useKindWords();
  const { language, list } = page;
  if (language === null || list === null) return <NamesByLanguage languages={page.languages} />;
  if (list.letters.length === 0) return null;
  const heading = lettersTitle(language) ?? t('list.notSure');
  return (
    <PhoneFold heading={heading} startsOpen className={underTheNamesClass}>
      <LetterLinks language={language} letters={list.letters} className="pb-4 sm:mt-3 sm:pb-0" />
    </PhoneFold>
  );
}

/**
 * The page once its names are here.
 *
 * @returns the page
 */
function NamesPageBody({ page }: { page: NamesPageData }) {
  const { list } = page;
  return (
    <PageContainer className="flex flex-col gap-4 pt-4 pb-16 sm:gap-6 sm:pt-6">
      <NamesHero page={page} />
      <HelpMePick languages={page.languages} hasLastNames={page.has_last_names} />
      <TenNames page={page}>
        <UnderTheNames page={page} />
      </TenNames>
      {list?.letters.length === 0 && (
        <div className="mt-4">
          <NameRows list={list} />
          <ListPageLinks list={list} />
        </div>
      )}
      <div className="mt-8 flex flex-col gap-12 sm:mt-14 sm:gap-20">
        <NameTips hasMeanings={page.has_meanings} />
        <NameQuestions hasMeanings={page.has_meanings} hasUncertain={page.has_uncertain} />
        <NamesClosing />
      </div>
    </PageContainer>
  );
}

/**
 * Renders the page, or what stands in its place.
 *
 * @param props.languageSlug - the language of the names, or null for the main page
 * @returns the page, a wait, an error or "This page isn't here"
 */
export function NamesPage({ languageSlug }: { languageSlug: string | null }) {
  const { data, isError } = useNamesPage(languageSlug);
  if (isError || data === undefined || data === null) {
    return <PageState isError={isError} isMissing={data === null} />;
  }
  return <NamesPageBody page={data} />;
}

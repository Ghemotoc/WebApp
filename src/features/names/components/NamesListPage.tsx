/**
 * NamesListPage: one letter of a language ("/character-names/swedish/t") and every later page of a
 * list ("/character-names/swedish/t/2", "/character-names/welsh/2") (S1-E3-28; the drawing
 * letter.html).
 *
 * From the top: the way back, the title with the letters under it, the names, "More names" and the
 * last band.
 * Who calls it: NamesRoute. What it calls: useNamesList → character_names_list().
 */
import { Link } from 'react-router';

import { PageContainer } from '@/components/ui/PageContainer';
import { namesLanguageWords, namesMainWords, type NamesAddress } from '@/lib/characterNames';

import type { NamesList } from '../api/characterNames';
import { useNamesList } from '../hooks/useCharacterNames';
import { useNamesKind } from '../hooks/useNamesKind';
import { useNamesLinks } from '../hooks/useNamesLinks';
import { useNamesTranslation } from '../registerNamesTranslations';

import { LetterLinks } from './LetterLinks';
import { ListPageLinks, NameRows } from './NameRows';
import { NamesClosing } from './NamesClosing';
import { PageState } from '@/app/shell/PageState';

/**
 * The green box: the title, the note about missing meanings and the links to the other lists.
 *
 * @returns the header
 */
function ListHeader({ list }: { list: NamesList }) {
  const { t, i18n } = useNamesTranslation();
  const kind = useNamesKind();
  const head = namesLanguageWords(i18n.language, list.language, {
    kind,
    letter: list.letter,
    page: list.page,
    isWorthListing: list.is_worth_listing,
    hasMeanings: list.has_meanings,
  });
  return (
    <header className="rounded-card bg-card-green px-4 py-6 sm:p-10">
      <title>{head.title}</title>
      <h1 className="m-0 type-title text-on-card wrap-break-word sm:type-display">
        {head.heading}
      </h1>
      {list.has_meanings && (
        <p className="m-0 mt-3 type-body text-on-card">{t('list.noMeaningNote')}</p>
      )}
      {list.letters.length > 0 && (
        <LetterLinks
          language={list.language}
          letters={list.letters}
          current={list.letter}
          className="mt-4 sm:mt-5"
        />
      )}
      <ListPageLinks list={list} />
    </header>
  );
}

/**
 * Renders the page, or what stands in its place.
 *
 * @param props.place - the language, the letter (empty for one list) and the page
 * @returns the page, a wait, an error or "This page isn't here"
 */
export function NamesListPage({ place }: { place: NamesAddress & { languageSlug: string } }) {
  const { i18n } = useNamesTranslation();
  const linkTo = useNamesLinks();
  const { data, isError } = useNamesList(place);
  if (isError || data === undefined || data === null) {
    return <PageState isError={isError} isMissing={data === null} />;
  }
  return (
    <PageContainer className="flex flex-col gap-4 pt-6 pb-16">
      <p className="m-0">
        <Link to={linkTo()} className="font-semibold text-link">
          {
            namesMainWords(i18n.language, {
              kind: place.kind,
              languageCount: 0,
              hasMeanings: false,
            }).heading
          }
        </Link>
      </p>
      <ListHeader list={data} />
      <NameRows list={data} />
      <div className="mt-8 sm:mt-14">
        <NamesClosing />
      </div>
    </PageContainer>
  );
}

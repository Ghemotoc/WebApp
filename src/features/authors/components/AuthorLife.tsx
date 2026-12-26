/**
 * AuthorLife: the biography of a classic writer with its sources, and the fun fact beside it
 * (story S1-E5-17; board A20).
 *
 * The texts start in the page's language, or in English when it has none yet, and the reader can
 * switch to another language they are written in. A writer without either text gets no section: no
 * empty box and no made-up words (Robert, 22 Dec 2026: "It needs to be 100% accurate").
 * Who shows it: AuthorPage. What it calls: Chip and biographyLanguages.
 */
import { useState } from 'react';

import { Chip } from '@/components/ui/Chip';
import { biographyLanguages } from '@/lib/classicAuthorTexts';
import { languageOwnName } from '@/lib/language-names';
import { languageAttributes } from '@/lib/text-direction';

import type { AuthorPageData } from '../api/authorPage';
import { useAuthorPagesTranslation } from '../registerAuthorPagesTranslations';

/**
 * The buttons that switch the texts' language.
 *
 * @returns the buttons, or nothing when the texts exist in one language
 */
function LanguageButtons(props: {
  languages: readonly string[];
  shown: string;
  onChange: (language: string) => void;
}) {
  const { t } = useAuthorPagesTranslation();
  if (props.languages.length < 2) return null;
  return (
    <div role="group" aria-label={t('life.language')} className="flex flex-wrap gap-2">
      {props.languages.map((language) => (
        <span key={language} {...languageAttributes(language)} className="inline-flex">
          <Chip
            isPressed={language === props.shown}
            onPressedChange={() => props.onChange(language)}
          >
            {languageOwnName(language)}
          </Chip>
        </span>
      ))}
    </div>
  );
}

/**
 * Where the facts come from; every link opens in a new tab.
 *
 * @returns the line, or nothing without sources
 */
function Sources({ sources }: { sources: AuthorPageData['sources'] }) {
  const { t } = useAuthorPagesTranslation();
  if (sources.length === 0) return null;
  return (
    <p className="m-0 type-meta text-ink-muted wrap-anywhere">
      {t('life.sources')}{' '}
      {sources.map((source, index) => (
        <span key={source.url}>
          {index > 0 && ' · '}
          <a
            href={source.url}
            rel="nofollow ugc noopener"
            target="_blank"
            className="hit-target text-link underline underline-offset-3"
          >
            {source.label}
          </a>
        </span>
      ))}
    </p>
  );
}

/**
 * The biography under its heading.
 *
 * @returns the heading, the language buttons, the paragraphs and the sources
 */
function Biography(props: {
  author: AuthorPageData;
  text: string;
  language: string;
  buttons: React.ReactNode;
}) {
  const { t } = useAuthorPagesTranslation();
  // An empty line in the text starts a new paragraph.
  const paragraphs = props.text.split(/\n\s*\n/);
  return (
    <div className="grid min-w-0 gap-4">
      <div className="flex flex-wrap items-center gap-x-4 gap-y-3">
        <h2 id="author-life" className="m-0 type-heading text-ink-heading">
          {t(`life.${props.author.pronoun ?? 'unknown'}`)}
        </h2>
        {props.buttons}
      </div>
      <div {...languageAttributes(props.language)} className="grid gap-4">
        {paragraphs.map((paragraph) => (
          <p key={paragraph} className="m-0 type-long wrap-anywhere">
            {paragraph}
          </p>
        ))}
      </div>
      <Sources sources={props.author.sources} />
    </div>
  );
}

/**
 * Renders the section.
 *
 * @param props.author - the page
 * @returns the life and the fun fact, or nothing when nobody has written them yet
 */
export function AuthorLife({ author }: { author: AuthorPageData }) {
  const { t, i18n } = useAuthorPagesTranslation();
  const languages = biographyLanguages(author.texts, i18n.language);
  const [picked, setPicked] = useState<string | null>(null);
  const shown = picked ?? languages[0];
  if (shown === undefined) return null;
  const { bio, fun_fact: funFact } = author.texts[shown] ?? {};
  const buttons = <LanguageButtons languages={languages} shown={shown} onChange={setPicked} />;
  const columns =
    bio !== undefined && funFact !== undefined
      ? 'min-[761px]:grid-cols-[minmax(0,1fr)_280px] min-[1181px]:grid-cols-[minmax(0,1fr)_440px]'
      : '';
  return (
    <section
      aria-labelledby={bio === undefined ? 'author-fun-fact' : 'author-life'}
      className={`grid grid-cols-[minmax(0,1fr)] items-start gap-6 min-[761px]:gap-10 min-[1181px]:gap-16 ${columns}`}
    >
      {bio === undefined ? (
        buttons
      ) : (
        <Biography author={author} text={bio} language={shown} buttons={buttons} />
      )}
      {funFact !== undefined && (
        <div className="grid min-w-0 gap-3 rounded-card bg-card-pink p-6 text-on-card min-[1181px]:p-8">
          <h2 id="author-fun-fact" className="m-0 type-label font-semibold text-on-card">
            {t('funFact')}
          </h2>
          <p
            {...languageAttributes(shown)}
            className="m-0 font-heading type-subheading font-normal wrap-anywhere"
          >
            {funFact}
          </p>
        </div>
      )}
    </section>
  );
}

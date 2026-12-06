/**
 * MissingTranslationNotice: what the reader shows for a chapter that isn't in the chosen language
 * yet (bundle TRANSLATE-1b, Robert, 16 Nov 2026; BOOKS B08, user story 2.8; redrawn to the new
 * look's board B08-ReaderMissing in NEWLOOK-5b).
 *
 * What it shows, in the reader's text column in place of the paper (the chapter bar above it says
 * "Chapter 5 of 6 · not in English yet"): a lilac box with the eyebrow "Chapter 5 · <title>", the
 * heading "This chapter isn't in English yet", how far the translation goes in the lead type,
 * "Read chapter 5 in Română" (the main button, to the original), "‹ Chapter 4" (the nearest
 * earlier chapter this language has) and the line about notifications: a follower of the story is
 * told when the chapter comes out in this language (notify_chapter_published(),
 * …_translate1_01_story_editions.sql). Under the box, as on the board: the chapter navigation,
 * About this story and the 728 × 90 advert. No comments: there is no text to comment on.
 * The reader's language choice stays as it is: neither button saves a language, so the next
 * chapter opens in the chosen language once it is translated (user story 2.8, criterion 3; only
 * ReadInSwitch saves the remembered edition).
 * Who shows it: ChapterReading (lazily), when get_chapter() answers `missing_translation`.
 * What it calls: ChapterNavigation, ChapterEndAboutWhenNear and PageAdSlot.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { chapterHeading, chapterPhrase } from '@/lib/chapter-kinds';
import { languageNameIn, languageOwnName } from '@/lib/language-names';

import type { MissingTranslation, ReaderChapter } from '../api/chapter';
import type { StoryPageData } from '../api/storyPage';
import { useEditionsTranslation } from '../registerEditionsTranslations';
import { languageAttributes } from '@/lib/text-direction';

import { ChapterEndAboutWhenNear } from './ChapterEndAboutWhenNear';
import { ChapterNavigation } from './ChapterNavigation';

/** What the notice needs. */
export interface MissingTranslationNoticeProps {
  /** The answer as a chapter with no text: the story, the number and the editions. */
  chapter: ReaderChapter;
  /** What is known about the missing translation. */
  missing: MissingTranslation;
}

/**
 * How far the translation goes: "Ana Vlad has translated chapters 1 to 4." Nothing when chapter
 * one itself is missing.
 *
 * @returns the sentence, or an empty string
 */
function useProgressSentence({ chapter, missing }: MissingTranslationNoticeProps): string {
  const { t } = useEditionsTranslation();
  // A classic names its translator; a member's story is translated by its writer.
  const translator = missing.translatorName ?? chapter.story.writer.displayName;
  if (missing.translatedThrough <= 0) return '';
  if (missing.translatedThrough === 1) return t('missing.translatedFirst', { translator });
  return t('missing.translatedThrough', {
    translator,
    through: missing.translatedThrough,
  });
}

/**
 * The two buttons as on board B08: the original now (the one main button), or "‹ Chapter 4", back
 * to the last chapter this language has (the quiet button, named "Back to chapter 4").
 */
function MissingActions({ chapter, missing }: MissingTranslationNoticeProps) {
  const { t } = useEditionsTranslation();
  const original = languageOwnName(missing.original.languageCode);
  return (
    <div className="flex flex-wrap items-center gap-3">
      <Link
        to={`/s/${missing.original.slug}/${missing.original.code}`}
        className={buttonClassName({ variant: 'primary', size: 'md' })}
      >
        {chapterPhrase(
          t,
          chapter,
          { numbered: 'missing.readOriginal', named: 'missing.readOriginalNamed' },
          { original },
        )}
      </Link>
      {chapter.previousCode !== null && missing.previousNumber !== null && (
        <Link
          to={`/s/${chapter.story.slug}/${chapter.previousCode}`}
          aria-label={t('missing.back', { number: missing.previousNumber })}
          className={buttonClassName({ variant: 'secondary', size: 'md' }, 'gap-1')}
        >
          <span aria-hidden="true">‹</span>
          {t('missing.chapter', { number: missing.previousNumber })}
        </Link>
      )}
    </div>
  );
}

/** What the reader's part for a missing chapter needs. */
export interface MissingTranslationPartProps extends MissingTranslationNoticeProps {
  /** The story page's facts (the chapter list and About this story), or null while they load. */
  story: StoryPageData | null;
}

/**
 * The lilac box of board B08: the eyebrow, the heading, the lead, the buttons and the line about
 * notifications.
 *
 * @returns the box
 */
function MissingBox({ chapter, missing }: MissingTranslationNoticeProps) {
  const { t, i18n } = useEditionsTranslation();
  const progressSentence = useProgressSentence({ chapter, missing });
  // The language as a word inside the sentence ("in English", "în engleză").
  const language = languageNameIn(chapter.story.languageCode, i18n.language);
  const original = languageOwnName(missing.original.languageCode);
  const title = t('missing.title', { language });
  return (
    <section
      aria-labelledby="missing-translation-title"
      className="mx-auto flex w-full max-w-[760px] flex-col items-start gap-4 rounded-card bg-hero p-6 md:p-8"
    >
      <title>{t('missing.documentTitle', { title, story: chapter.story.title })}</title>
      {/* The eyebrow: the chapter and its title, which is in the original's language, so that
          part says so for screen readers. */}
      <p className="m-0 eyebrow">
        {chapterHeading(t, chapter)}
        {' · '}
        <span {...languageAttributes(missing.original.languageCode)}>{missing.original.title}</span>
      </p>
      <h1
        id="missing-translation-title"
        className="m-0 type-title break-words text-ink-heading lg:type-display"
      >
        {title}
      </h1>
      <p className="m-0 type-lead text-ink">
        {progressSentence !== '' && `${progressSentence} `}
        {chapterPhrase(
          t,
          chapter,
          { numbered: 'missing.body', named: 'missing.bodyNamed' },
          { original, language },
        )}
      </p>
      <MissingActions chapter={chapter} missing={missing} />
      <p className="m-0 type-meta text-ink-muted">
        {chapterPhrase(
          t,
          chapter,
          { numbered: 'missing.follow', named: 'missing.followNamed' },
          { language },
        )}
      </p>
    </section>
  );
}

/**
 * The next chapter for the navigation: the next one in the story's list when this language has
 * it; otherwise none, since the database names no next chapter for a missing one.
 *
 * @param chapter - the missing chapter
 * @param story - the story page's facts, or null
 * @returns the chapter with its next code filled in where known
 */
function withNextFromList(chapter: ReaderChapter, story: StoryPageData | null): ReaderChapter {
  const next = story?.chapters.find((row) => row.number === chapter.number + 1);
  if (next === undefined || !next.isTranslated) return chapter;
  return { ...chapter, nextCode: next.code, nextKind: next.kind, nextKindNumber: next.kindNumber };
}

/**
 * Renders the reader's part for a chapter not in this language yet, as board B08 draws it: the
 * box, then the chapter navigation, About this story and the 728 × 90 advert.
 *
 * @returns the parts in reading order
 */
export function MissingTranslationNotice({ chapter, missing, story }: MissingTranslationPartProps) {
  return (
    <>
      <MissingBox chapter={chapter} missing={missing} />
      <ChapterNavigation chapter={withNextFromList(chapter, story)} story={story} />
      <ChapterEndAboutWhenNear story={story} chapterTotal={chapter.total} />
      <PageAdSlot
        pageKey="chapter"
        position={1}
        context={{ storySlug: chapter.story.slug, language: chapter.story.languageCode }}
        className="mx-auto mt-10 flex w-full max-w-[760px] justify-center"
      />
    </>
  );
}

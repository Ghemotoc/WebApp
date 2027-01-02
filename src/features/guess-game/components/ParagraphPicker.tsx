/**
 * ParagraphPicker: the left side of the page "Guess the title" (S1-E11-114; board D24): the chapter,
 * and its paragraphs with a checkbox each.
 *
 * With three picked, the other boxes can't be ticked and a line says why. A picked paragraph has a tick
 * and the sky color, so the choice is never told by color alone (WCAG 1.4.1).
 * Who shows it: GuessGamePage. What it calls: useGuessGameParagraphs, Select and PassageLines.
 */
import { Notice } from '@/components/ui/Notice';
import { PassageLines } from '@/components/ui/PassageLines';
import { Select } from '@/components/ui/Select';
import { languageAttributes } from '@/lib/text-direction';
import { cn } from '@/lib/utils';

import { pickLimit, type GuessGameChapter, type GuessGameParagraph } from '../api/guessGame';
import { useGuessGameParagraphs } from '../hooks/useGuessGame';
import { isSameParagraph } from '../lib/picks';
import { useGuessGameTranslation } from '../registerGuessGameTranslations';

/** What one paragraph's row needs. */
interface ParagraphRowProps {
  paragraph: GuessGameParagraph;
  languageCode: string;
  isPicked: boolean;
  /** True when three others are picked. */
  isFull: boolean;
  onToggle: (paragraph: GuessGameParagraph) => void;
}

/** One paragraph: the whole row is the checkbox's label, so a press anywhere on it counts. */
function ParagraphRow({ paragraph, languageCode, isPicked, isFull, onToggle }: ParagraphRowProps) {
  const isDisabled = isFull && !isPicked;
  return (
    <li>
      <label
        className={cn(
          'flex items-start gap-3 rounded-card p-4 sm:gap-4 sm:px-6 sm:py-5',
          isPicked ? 'bg-card-sky text-on-card' : 'bg-surface text-ink-heading',
          isDisabled ? 'cursor-not-allowed' : 'cursor-pointer',
        )}
      >
        <input
          type="checkbox"
          className="mt-1 size-5 shrink-0 accent-primary"
          checked={isPicked}
          disabled={isDisabled}
          aria-describedby="guess-game-picked"
          onChange={() => onToggle(paragraph)}
        />
        <span
          {...languageAttributes(languageCode)}
          className="min-w-0 flex-1 font-story type-reading wrap-anywhere"
        >
          <PassageLines passage={paragraph.passage} />
        </span>
      </label>
    </li>
  );
}

/** What the picker needs. */
export interface ParagraphPickerProps {
  story: { slug: string; languageCode: string };
  chapters: GuessGameChapter[];
  chapterCode: string;
  onChapter: (code: string) => void;
  picks: GuessGameParagraph[];
  onToggle: (paragraph: GuessGameParagraph) => void;
}

/**
 * Renders the chapter's drop-down and its paragraphs.
 *
 * @returns the section
 */
export function ParagraphPicker(props: ParagraphPickerProps) {
  const { story, chapters, chapterCode, onChapter, picks, onToggle } = props;
  const { t } = useGuessGameTranslation();
  const { paragraphs, loadFailed } = useGuessGameParagraphs(story.slug, chapterCode);
  const isFull = picks.length >= pickLimit;
  const chapterName = ({ position, title }: GuessGameChapter) =>
    title === ''
      ? t('page.chapterUntitled', { number: position })
      : t('page.chapterOption', { number: position, title });
  return (
    <section aria-labelledby="guess-game-pick-heading" className="flex min-w-0 flex-col gap-4">
      <div className="flex flex-wrap items-center justify-between gap-x-4 gap-y-3">
        <h2 id="guess-game-pick-heading" className="m-0 type-heading">
          {t('page.pickHeading')}
        </h2>
        <Select
          id="guess-game-chapter"
          label={t('page.chapter')}
          options={chapters.map((chapter) => ({
            value: chapter.code,
            label: chapterName(chapter),
          }))}
          value={chapterCode}
          onChange={onChapter}
          placement="form"
        />
      </div>
      <p
        id="guess-game-picked"
        aria-live="polite"
        className="m-0 max-w-none type-meta text-ink-muted"
      >
        {isFull ? t('page.full') : t('page.picked', { count: picks.length, limit: pickLimit })}
      </p>
      {loadFailed && <Notice tone="error">{t('page.problems.failed')}</Notice>}
      <ul className="m-0 flex list-none flex-col gap-3 p-0">
        {paragraphs.map((paragraph) => (
          <ParagraphRow
            key={paragraph.paragraphKey}
            paragraph={paragraph}
            languageCode={story.languageCode}
            isPicked={picks.some((pick) => isSameParagraph(pick, paragraph))}
            isFull={isFull}
            onToggle={onToggle}
          />
        ))}
      </ul>
    </section>
  );
}

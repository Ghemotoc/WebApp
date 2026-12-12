/**
 * SeriesJoinForm: the choices on "What <book> brings" (PREMIUM-2c, board E41): the same-name
 * pairs first, then "Other items", then Add to the series (the page's one main button), Back and
 * the note that the storyline, chapter plans and marketing page stay with the book.
 *
 * Add to the series sends every choice at once; the words a choice writes (the "(book 2)" name and
 * the idea keeping the book's notes) are made here in the writer's language (CLAUDE.md rule 4).
 * Back is a quiet button beside it and a line above the row closes the list (board E41, NEWLOOK-8b).
 * Who uses it: SeriesJoinPage. What it calls: SeriesJoinPairCard, SeriesJoinOthers, the page's
 * apply() (hooks/useSeriesJoin.ts), PremiumNote and lib/seriesJoin.ts.
 */
import { useState } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { PremiumNote } from '@/features/premium/components/PremiumNote';

import { refusalHintOf } from '../api/checkedAnswer';
import type {
  JoinPair,
  OtherItemChoice,
  SameNameChoice,
  SeriesJoinChoices,
} from '../api/seriesJoin';
import { defaultOtherChoices, mergePicks, pairLines } from '../lib/seriesJoin';
import { lineLabelOf, lineValueOf } from '../lib/seriesJoinWords';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesJoinOthers } from './SeriesJoinOthers';
import { SeriesJoinPairCard, type PairState } from './SeriesJoinPairCard';

/** The translate function the words use. */
type Translate = ReturnType<typeof useAtlasTranslation>['t'];

/** A pair's starting choice: Merge into one, every differing line kept from the series. */
const startingPairState: PairState = { choice: 'merge', bookPicks: new Set<string>() };

/** What the form needs. */
interface SeriesJoinFormProps {
  choices: SeriesJoinChoices;
  apply: (choices: { sameName: SameNameChoice[]; items: OtherItemChoice[] }) => Promise<void>;
  /** Where to go once the book is in: the next book, or the series Atlas. */
  onDone: () => void;
}

/**
 * The book's lines as one note, for "Use the series one here".
 *
 * @param pair - the pair
 * @param bookTitle - the book's title
 * @param t - the Atlas words
 * @returns "Notes on Mara Rus from …:" and one "Label: value" line each, or '' with no lines
 */
function ideaBodyFor(pair: JoinPair, bookTitle: string, t: Translate): string {
  const lines = pairLines(pair)
    .filter((line) => line.bookValue !== '')
    .map((line) => `${lineLabelOf(line.key, t)}: ${lineValueOf(line.key, line.bookValue, t)}`);
  if (lines.length === 0) return '';
  return t('series.join.ideaBody', {
    name: pair.bookItem.name,
    title: bookTitle,
    lines: lines.join('\n'),
  });
}

/**
 * One pair's choice in the database's shape.
 *
 * @param pair - the pair
 * @param state - what the writer chose
 * @param choices - the page's answer, for the book's title and number
 * @param t - the Atlas words
 * @returns the choice to send
 */
function toSameNameChoice(
  pair: JoinPair,
  state: PairState,
  choices: SeriesJoinChoices,
  t: Translate,
): SameNameChoice {
  const both = { kind: pair.kind, bookId: pair.bookItem.id, seriesId: pair.seriesItem.id };
  if (state.choice === 'merge') {
    return { ...both, choice: 'merge', picks: mergePicks(pairLines(pair), state.bookPicks) };
  }
  if (state.choice === 'keep_both') {
    const newName = t('series.join.bookName', {
      name: pair.bookItem.name,
      number: choices.book.number,
    });
    return { ...both, choice: 'keep_both', newName };
  }
  return { ...both, choice: 'use_series', ideaBody: ideaBodyFor(pair, choices.book.title, t) };
}

/**
 * The form's foot: what went wrong, if anything, then Add to the series, Back and the note.
 *
 * @param props.seriesSlug - the series' address, for Back
 * @param props.failure - the last refusal, if any
 * @param props.isSaving - true while the choices are being sent
 * @param props.onAdd - Add to the series
 * @returns the notes and the button row
 */
function SeriesJoinFooter({
  seriesSlug,
  failure,
  isSaving,
  onAdd,
}: {
  seriesSlug: string;
  failure: 'none' | 'premium' | 'failed';
  isSaving: boolean;
  onAdd: () => void;
}) {
  const { t } = useAtlasTranslation();
  return (
    <div className="flex flex-col gap-4 border-t border-border pt-6">
      <div aria-live="polite">
        {failure === 'premium' && <PremiumNote sentence={t('series.premiumNote')} />}
        {failure === 'failed' && <Notice tone="error">{t('series.join.failed')}</Notice>}
      </div>
      <ButtonRow>
        <Button onClick={onAdd} disabled={isSaving}>
          {t('series.join.add')}
        </Button>
        <Link
          to={`/plan/series/${seriesSlug}`}
          className={buttonClassName({ variant: 'secondary' })}
        >
          {t('series.join.back')}
        </Link>
        <p className="m-0 type-meta text-ink-muted">{t('series.join.stays')}</p>
      </ButtonRow>
    </div>
  );
}

/**
 * Renders the form.
 *
 * @returns the pairs, the other items and the buttons
 */
export function SeriesJoinForm({ choices, apply, onDone }: SeriesJoinFormProps) {
  const { t } = useAtlasTranslation();
  const [pairStates, setPairStates] = useState<PairState[]>(() =>
    choices.sameName.map(() => startingPairState),
  );
  const [otherChoices, setOtherChoices] = useState(() => defaultOtherChoices(choices.others));
  const [failure, setFailure] = useState<'none' | 'premium' | 'failed'>('none');
  const [isSaving, setIsSaving] = useState(false);

  /** Add to the series: sends every choice, then goes on, or says why not. */
  async function addToSeries() {
    setFailure('none');
    setIsSaving(true);
    try {
      // Step 1: each pair's choice, in the writer's language, then the other items as they stand.
      const sameName = choices.sameName.map((pair, index) =>
        toSameNameChoice(pair, pairStates[index] ?? startingPairState, choices, t),
      );
      await apply({ sameName, items: otherChoices });
      onDone();
    } catch (error: unknown) {
      // Step 2: once premium closes, moving and merging are premium (PREMIUM-1).
      setFailure(refusalHintOf(error) === 'premium' ? 'premium' : 'failed');
    } finally {
      setIsSaving(false);
    }
  }

  /** The words "Mara Rus (book 2)" for one pair's Keep both. */
  function keptName(pair: JoinPair): string {
    return t('series.join.bookName', { name: pair.bookItem.name, number: choices.book.number });
  }

  return (
    <div className="flex min-w-0 flex-col gap-10">
      {choices.sameName.map((pair, index) => (
        <SeriesJoinPairCard
          key={pair.bookItem.id}
          pair={pair}
          bookTitle={choices.book.title}
          keptName={keptName(pair)}
          state={pairStates[index] ?? startingPairState}
          onChange={(state) =>
            setPairStates((all) => all.map((one, at) => (at === index ? state : one)))
          }
        />
      ))}
      <SeriesJoinOthers others={choices.others} choices={otherChoices} onChange={setOtherChoices} />
      <SeriesJoinFooter
        seriesSlug={choices.series.slug}
        failure={failure}
        isSaving={isSaving}
        onAdd={() => void addToSeries()}
      />
    </div>
  );
}

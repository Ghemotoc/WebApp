/**
 * MakeSeriesForm: the inside of "Make a series" (story PREMIUM-2a, board E39).
 *
 * The lead line, "Name of the series" (up to 120 characters), the suggestion from old plans when
 * two or more share a series name (its name filled in and its books ticked; nothing is made until
 * Next), the stories to tick and order, then "Next: what the books bring" and Cancel, and the
 * "Free while we test" notice. Next makes the series and opens "What <book> brings" for each book
 * in turn (PREMIUM-2c, board E41), then its Atlas; a refusal says why in
 * plain words, and a free writer once premium closes sees the Premium note (board E44).
 * Who uses it: MakeSeriesDialog. What it calls: useMySeries (my_series(), series_suggestions(),
 * create_series()), useMyStories, SeriesStoryPicker, PremiumTestNotice and PremiumNote.
 */
import { useState } from 'react';
import { useNavigate } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { TextInput } from '@/components/ui/TextInput';
import { PremiumNote } from '@/features/premium/components/PremiumNote';
import { PremiumTestNotice } from '@/features/premium/components/PremiumTestNotice';
import { useMyStories } from '@/features/writing/hooks/useMyStories';
import { useMissingField } from '@/lib/forms/useMissingField';

import type { MySeries, SeriesSuggestion } from '../api/series';
import { refusalHintOf } from '../api/checkedAnswer';
import { useMySeries } from '../hooks/useSeries';
import { joinAddress } from '../lib/seriesJoin';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesStoryPicker } from './SeriesStoryPicker';

/** The name box's ID, so a missing name can take the focus there. */
const nameBoxId = 'series-name';

/** For each story already in a series, that series' name. */
function otherSeriesNames(series: MySeries[]): Map<string, string> {
  const names = new Map<string, string>();
  for (const oneSeries of series) {
    for (const book of oneSeries.books) names.set(book.storyId, oneSeries.name);
  }
  return names;
}

/** What went wrong on Next: nothing, a plain message, or the Premium note. */
type Failure = { kind: 'none' } | { kind: 'premium' } | { kind: 'message'; text: string };

/** The plain message (or the Premium note) for a refusal. */
function failureOf(error: unknown, t: (key: string) => string): Failure {
  const hint = refusalHintOf(error);
  if (hint === 'premium') return { kind: 'premium' };
  if (hint === 'in_another_series')
    return { kind: 'message', text: t('series.dialog.inAnotherSeries') };
  if (hint === 'name_too_long') return { kind: 'message', text: t('series.dialog.nameTooLong') };
  return { kind: 'message', text: t('series.dialog.failed') };
}

/**
 * The form's state and its Next: a name, then at least one book, then create_series() and
 * "What the books bring" for each book (PREMIUM-2c), then the series Atlas. The button never greys out; pressed too early it says what is missing.
 *
 * @param suggestion - the old plans' series name and books to start from, if any
 * @returns the fields, what went wrong and makeSeries()
 */
function useMakeSeriesForm(suggestion: SeriesSuggestion | undefined) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  const { create } = useMySeries();
  const { stories } = useMyStories();
  const [name, setName] = useState(suggestion?.name ?? '');
  const [chosenIds, setChosenIds] = useState<string[]>(suggestion?.storyIds ?? []);
  const [booksProblem, setBooksProblem] = useState<string | null>(null);
  const [failure, setFailure] = useState<Failure>({ kind: 'none' });
  const [isSaving, setIsSaving] = useState(false);
  const nameMissing = useMissingField(name.trim() === '', nameBoxId);

  /** Checks the form, makes the series and opens its Atlas, or says why not. */
  async function makeSeries() {
    // Step 1: a name, then at least one book.
    setFailure({ kind: 'none' });
    if (!nameMissing.isReadyToSend()) return;
    if (chosenIds.length === 0) {
      setBooksProblem(t('series.dialog.booksRequired'));
      document.getElementById('series-books')?.focus();
      return;
    }
    setBooksProblem(null);
    // Step 2: the database makes it (and checks every rule again), then "What the books bring"
    // opens for each book in turn (board E41); a book with nothing of its own is skipped there.
    setIsSaving(true);
    try {
      const seriesSlug = await create(name, chosenIds);
      const bookSlugs = chosenIds.map((id) => stories.find((story) => story.id === id)?.slug ?? '');
      const [firstSlug = '', ...rest] = bookSlugs.filter((slug) => slug !== '');
      const address =
        firstSlug === '' ? `/plan/series/${seriesSlug}` : joinAddress(seriesSlug, firstSlug, rest);
      await navigate(address);
    } catch (error: unknown) {
      setFailure(failureOf(error, t));
    } finally {
      setIsSaving(false);
    }
  }

  const isNameShownMissing = nameMissing.isShown && name.trim() === '';
  const nameProblem = isNameShownMissing ? t('series.dialog.nameRequired') : undefined;
  return {
    name,
    setName,
    nameProblem,
    chosenIds,
    setChosenIds,
    booksProblem,
    failure,
    isSaving,
    makeSeries,
  };
}

/** A refusal in plain words, or the Premium note (board E44). */
function MakeSeriesFailure({ failure }: { failure: Failure }) {
  const { t } = useAtlasTranslation();
  return (
    <div aria-live="polite">
      {failure.kind === 'message' && <Notice tone="error">{failure.text}</Notice>}
      {failure.kind === 'premium' && <PremiumNote sentence={t('series.premiumNote')} />}
    </div>
  );
}

/**
 * The line saying old plans already share a series name (board E39, NEWLOOK-8b): plain words with
 * the i, not a tinted box. Two plans read "Two plans … Both books", as the board words it; more
 * give the count.
 */
function SuggestionLine({ suggestion }: { suggestion: SeriesSuggestion }) {
  const { t } = useAtlasTranslation();
  const count = suggestion.storyIds.length;
  const key = count === 2 ? 'series.dialog.suggestionTwo' : 'series.dialog.suggestion';
  return (
    <p className="m-0 flex items-start gap-2 type-body text-ink">
      <ActionIcon name="info" size={16} className="mt-1 shrink-0" />
      {t(key, { count, name: suggestion.name })}
    </p>
  );
}

/**
 * Renders the form.
 *
 * @param props.suggestion - the old plans' series name to start from, if any
 * @param props.onCancel - closes the dialog
 * @returns the form
 */
export function MakeSeriesForm({
  suggestion,
  onCancel,
}: {
  suggestion: SeriesSuggestion | undefined;
  onCancel: () => void;
}) {
  const { t } = useAtlasTranslation();
  const { stories } = useMyStories();
  const { series } = useMySeries();
  const form = useMakeSeriesForm(suggestion);
  const liveStories = stories.filter((story) => story.deletedAt === null);
  return (
    <form
      className="flex min-w-0 flex-col gap-4"
      onSubmit={(event) => {
        event.preventDefault();
        void form.makeSeries();
      }}
    >
      <p className="m-0 type-meta">{t('series.dialog.lead')}</p>
      <TextInput
        id={nameBoxId}
        label={t('series.dialog.name')}
        hint={t('series.dialog.nameHint')}
        maxLength={120}
        value={form.name}
        errorMessage={form.nameProblem}
        onChange={(event) => form.setName(event.target.value)}
      />
      {suggestion !== undefined && <SuggestionLine suggestion={suggestion} />}
      <SeriesStoryPicker
        stories={liveStories}
        otherSeriesOf={otherSeriesNames(series ?? [])}
        chosenIds={form.chosenIds}
        onChange={form.setChosenIds}
        problem={form.booksProblem}
      />
      <ButtonRow>
        <Button type="submit" disabled={form.isSaving}>
          {t('series.dialog.next')}
        </Button>
        <Button variant="secondary" onClick={onCancel}>
          {t('series.dialog.cancel')}
        </Button>
      </ButtonRow>
      <MakeSeriesFailure failure={form.failure} />
      <PremiumTestNotice sentence={t('series.premiumSentence')} />
    </form>
  );
}

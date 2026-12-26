/**
 * KeptTextQuoteField: "Which text is the decision about?", in the decision form of a case whose text was
 * changed or deleted after the report (story S1-E10-40; Laura, LEGAL, 26 Dec 2026; DSA art. 17(3)(b)).
 *
 * The person must be able to see which words the decision is about, also when they changed them since.
 * The moderator picks the kept text and copies the words; the statement of reasons shows them with the
 * day. Words that may not be repeated are described in the message instead, and the form says so.
 * Who shows it: DecisionForm, for any action but "No action". What it needs: quotableTextOf().
 */
import { useTranslation } from 'react-i18next';

import { Select } from '@/components/ui/Select';
import { Textarea } from '@/components/ui/Textarea';

import { keptAtText, otherQuoteChoices, quoteLimit } from '../lib/keptText';
import type { QuotableText, QuoteChoice } from '../lib/keptText';

/** What the field needs. */
interface KeptTextQuoteFieldProps {
  quotable: QuotableText;
  choice: QuoteChoice;
  onChange: (choice: QuoteChoice) => void;
  problem: 'text_missing' | 'words_missing' | null;
}

/**
 * The words to quote, once a kept text is chosen.
 *
 * @returns the text box and its error line
 */
function QuotedWords({ choice, onChange, problem }: Omit<KeptTextQuoteFieldProps, 'quotable'>) {
  const { t } = useTranslation('moderation');
  return (
    <div className="flex flex-col gap-2">
      <Textarea
        id="decision-quote-words"
        label={t('keptText.quote.words')}
        hint={t('keptText.quote.wordsHint')}
        rows={3}
        maxLength={quoteLimit}
        value={choice.words}
        aria-invalid={problem === 'words_missing' ? true : undefined}
        onChange={(event) => onChange({ ...choice, words: event.target.value })}
      />
      {problem === 'words_missing' && (
        <p role="alert" className="m-0 type-body text-destructive">
          {t('keptText.quote.wordsMissing')}
        </p>
      )}
    </div>
  );
}

/**
 * Renders the field.
 *
 * @returns the drop-down with the words to quote, or only the reminder when nothing may be quoted
 */
export function KeptTextQuoteField(props: KeptTextQuoteFieldProps) {
  const { quotable, choice, onChange, problem } = props;
  const { t, i18n } = useTranslation('moderation');
  // Step 1: words that may not be repeated are described, with the day they were kept. In a
  // safeguarding case the letter names only the rule.
  if (!quotable.mayQuote) {
    const reminder = quotable.isChildSafety ? 'nameRuleOnly' : 'describe';
    return <p className="m-0 type-body text-ink-muted">{t(`keptText.quote.${reminder}`)}</p>;
  }
  // Step 2: every kept text by its day, then the text of now, then "described".
  const options = [
    { value: '', label: t('case.form.daysChoose') },
    ...quotable.versions.map((version) => ({
      value: version.id,
      label: t('keptText.quote.textOf', { when: keptAtText(version.keptAt, i18n.language) }),
    })),
    ...otherQuoteChoices.map((value) => ({ value, label: t(`keptText.quote.${value}`) })),
  ];
  const isKeptText = quotable.versions.some((version) => version.id === choice.textId);
  return (
    <>
      <div className="flex flex-col gap-2">
        <Select
          id="decision-quote-text"
          label={t('keptText.quote.label')}
          isLabelVisible
          value={choice.textId}
          onChange={(textId) => onChange({ ...choice, textId })}
          options={options}
        />
        {problem === 'text_missing' && (
          <p role="alert" className="m-0 type-body text-destructive">
            {t('keptText.quote.textMissing')}
          </p>
        )}
        {choice.textId === 'described' && (
          <p className="m-0 type-body text-ink-muted">{t('keptText.quote.describe')}</p>
        )}
      </div>
      {isKeptText && <QuotedWords choice={choice} onChange={onChange} problem={problem} />}
    </>
  );
}

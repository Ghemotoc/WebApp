/**
 * GuideExtrasFields: a guide's classic example (optional), its "Try it" exercise, with the parts that
 * make it a challenge, and up to three next guides (stories GUIDES-4 and S1-E11-125; staff board S11;
 * board A13 shows them on the guide page).
 *
 * Who shows it: GuideForm. What it calls: the website editors' CountedField, GuidePartFields and
 * GuideSelectField.
 */
import { useTranslation } from 'react-i18next';

import { TextInput } from '@/components/ui/TextInput';
import { CountedField } from '@/features/website/components/staff/CountedField';
import { languageAttributes } from '@/lib/text-direction';
import { guideLimits, type GuideExample, type GuideTryIt } from '@/schemas/guides';

import { guideFieldIdOf } from '../../lib/guideForm';
import { challengeParts, exampleExtraParts } from '../../lib/guideParts';

import type { GuideFieldsProps } from './guideFieldsProps';
import { GuidePartFields } from './GuidePartFields';
import { GuideSelectField } from './GuideSelectField';

/** The example's text fields. */
const exampleFields = [
  { part: 'title', isMultiline: false },
  { part: 'author', isMultiline: false },
  { part: 'text', isMultiline: true },
] as const;

/**
 * The classic example.
 *
 * @returns its fieldset
 */
function ExampleFields(props: GuideFieldsProps) {
  const { guide, language, labelOf, problemOf, onChange, englishGuide } = props;
  const { t } = useTranslation('guidesAdmin');
  const example: GuideExample = guide.example ?? { title: '', author: '', text: '', link: '' };
  const change = (next: GuideExample) => onChange({ ...guide, example: next });
  return (
    <fieldset className="m-0 flex flex-col gap-3 border-0 p-0">
      <legend className="mb-1 type-body text-ink-muted">{t('hints.example')}</legend>
      {exampleFields.map(({ part, isMultiline }) => (
        <CountedField
          key={part}
          id={guideFieldIdOf(`example.${part}`)}
          label={labelOf(`example.${part}`)}
          value={example[part]}
          isMultiline={isMultiline}
          rows={3}
          {...languageAttributes(language)}
          serverProblem={problemOf(`example.${part}`)}
          onChange={(value) => change({ ...example, [part]: value })}
        />
      ))}
      <TextInput
        id={guideFieldIdOf('example.link')}
        label={labelOf('example.link')}
        hint={t('hints.exampleLink')}
        value={example.link}
        // The book is the English guide's, in every language.
        disabled={englishGuide?.example !== undefined}
        onChange={(event) => change({ ...example, link: event.target.value })}
      />
      <GuidePartFields
        parts={exampleExtraParts}
        value={{ ...example }}
        path="example"
        language={language}
        isLocked={englishGuide !== null}
        problemOf={problemOf}
        onChange={(next) => change(next as unknown as GuideExample)}
      />
    </fieldset>
  );
}

/**
 * The "Try it" exercise: its title, what to write, its minutes and the parts of a challenge.
 *
 * @returns its fields
 */
function TryItFields(props: GuideFieldsProps) {
  const { guide, language, labelOf, problemOf, onChange, englishGuide } = props;
  const { t } = useTranslation('websiteAdmin');
  const change = (next: GuideTryIt) => onChange({ ...guide, tryIt: next });
  const minutesProblem = problemOf('tryIt.minutes');
  return (
    <div className="flex flex-col gap-3">
      <CountedField
        id={guideFieldIdOf('tryIt.title')}
        label={labelOf('tryIt.title')}
        value={guide.tryIt.title}
        {...languageAttributes(language)}
        serverProblem={problemOf('tryIt.title')}
        onChange={(title) => change({ ...guide.tryIt, title })}
      />
      <CountedField
        id={guideFieldIdOf('tryIt.text')}
        label={labelOf('tryIt.text')}
        value={guide.tryIt.text}
        isMultiline
        {...languageAttributes(language)}
        serverProblem={problemOf('tryIt.text')}
        onChange={(text) => change({ ...guide.tryIt, text })}
      />
      <div className="w-[200px]">
        <TextInput
          id={guideFieldIdOf('tryIt.minutes')}
          type="number"
          min={1}
          max={guideLimits.tryItMinutes}
          label={labelOf('tryIt.minutes')}
          value={String(guide.tryIt.minutes)}
          disabled={englishGuide !== null}
          errorMessage={minutesProblem === null ? undefined : t(`problems.${minutesProblem}`)}
          onChange={(event) => change({ ...guide.tryIt, minutes: Number(event.target.value) })}
        />
      </div>
      <GuidePartFields
        parts={challengeParts}
        value={{ ...guide.tryIt }}
        path="tryIt"
        language={language}
        isLocked={englishGuide !== null}
        problemOf={problemOf}
        onChange={(next) => change(next as unknown as GuideTryIt)}
      />
    </div>
  );
}

/**
 * Up to three next guides, as drop-downs; the first carries the database's problem.
 *
 * @returns the fieldset
 */
function RelatedFields({ guide, labelOf, problemOf, onChange, choices }: GuideFieldsProps) {
  const { t } = useTranslation('guidesAdmin');
  const slots = Array.from(
    { length: guideLimits.related },
    (_, index) => guide.related[index] ?? '',
  );
  const change = (slot: number, key: string) => {
    const next = slots.map((old, index) => (index === slot ? key : old));
    onChange({ ...guide, related: next.filter((picked) => picked !== '') });
  };
  return (
    <fieldset className="m-0 flex flex-col gap-3 border-0 p-0">
      <legend className="mb-1 type-body font-semibold text-ink">{labelOf('related')}</legend>
      <p className="m-0 type-body text-ink-muted">{t('hints.related')}</p>
      <div className="grid gap-4 md:grid-cols-3">
        {slots.map((key, slot) => (
          <GuideSelectField
            key={`related-${String(slot)}`}
            id={slot === 0 ? guideFieldIdOf('related') : `guide-field-related-${String(slot + 1)}`}
            label={`${labelOf('related')} ${String(slot + 1)}`}
            options={[{ value: '', label: t('noneChosen') }, ...choices.guides]}
            value={key}
            problem={slot === 0 ? problemOf('related') : null}
            onChange={(picked) => change(slot, picked)}
          />
        ))}
      </div>
    </fieldset>
  );
}

/**
 * Renders the extras.
 *
 * @returns the fields
 */
export function GuideExtrasFields(props: GuideFieldsProps) {
  return (
    <>
      <ExampleFields {...props} />
      <TryItFields {...props} />
      <RelatedFields {...props} />
    </>
  );
}

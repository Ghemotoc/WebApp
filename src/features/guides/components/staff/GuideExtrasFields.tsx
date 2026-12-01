/**
 * GuideExtrasFields: a guide's classic example (optional), its "Try it" exercise and up to three
 * next guides (story GUIDES-4; staff board S11; board A13 shows them on the guide page).
 *
 * Who shows it: GuideForm. What it calls: the website editors' CountedField and GuideSelectField.
 */
import { useTranslation } from 'react-i18next';

import { TextInput } from '@/components/ui/TextInput';
import { CountedField } from '@/features/website/components/staff/CountedField';
import { languageAttributes } from '@/lib/text-direction';
import { guideLimits, type GuideExample, type GuideTryIt } from '@/schemas/guides';

import { guideFieldIdOf } from '../../lib/guideForm';

import type { GuideFieldsProps } from './guideFieldsProps';
import { GuideSelectField } from './GuideSelectField';

/** The example's text fields and their limits. */
const exampleFields = [
  { part: 'title', limit: guideLimits.exampleTitle, isMultiline: false },
  { part: 'author', limit: guideLimits.exampleAuthor, isMultiline: false },
  { part: 'text', limit: guideLimits.exampleText, isMultiline: true },
] as const;

/**
 * The classic example.
 *
 * @returns its fieldset
 */
function ExampleFields({ guide, language, labelOf, problemOf, onChange }: GuideFieldsProps) {
  const { t } = useTranslation('guidesAdmin');
  const example: GuideExample = guide.example ?? { title: '', author: '', text: '', link: '' };
  const change = (next: GuideExample) => onChange({ ...guide, example: next });
  return (
    <fieldset className="m-0 flex flex-col gap-3 border-0 p-0">
      <legend className="mb-1 type-body text-ink-muted">{t('hints.example')}</legend>
      {exampleFields.map(({ part, limit, isMultiline }) => (
        <CountedField
          key={part}
          id={guideFieldIdOf(`example.${part}`)}
          label={labelOf(`example.${part}`)}
          value={example[part]}
          limit={limit}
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
        onChange={(event) => change({ ...example, link: event.target.value })}
      />
    </fieldset>
  );
}

/**
 * The "Try it" exercise.
 *
 * @returns its fields
 */
function TryItFields({ guide, language, labelOf, problemOf, onChange }: GuideFieldsProps) {
  const { t } = useTranslation('websiteAdmin');
  const change = (next: GuideTryIt) => onChange({ ...guide, tryIt: next });
  const minutesProblem = problemOf('tryIt.minutes');
  return (
    <div className="flex flex-col gap-3">
      <CountedField
        id={guideFieldIdOf('tryIt.title')}
        label={labelOf('tryIt.title')}
        value={guide.tryIt.title}
        limit={guideLimits.tryItTitle}
        {...languageAttributes(language)}
        serverProblem={problemOf('tryIt.title')}
        onChange={(title) => change({ ...guide.tryIt, title })}
      />
      <CountedField
        id={guideFieldIdOf('tryIt.text')}
        label={labelOf('tryIt.text')}
        value={guide.tryIt.text}
        limit={guideLimits.tryItText}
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
          errorMessage={minutesProblem === null ? undefined : t(`problems.${minutesProblem}`)}
          onChange={(event) => change({ ...guide.tryIt, minutes: Number(event.target.value) })}
        />
      </div>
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

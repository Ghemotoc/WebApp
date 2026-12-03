/**
 * GuideBasicsFields: a guide's title, card line and the line under the title, where it sits (area,
 * level, place, minutes), who wrote it, where else it shows and its review date (story GUIDES-4;
 * staff board S11).
 *
 * Who shows it: GuideForm. What it calls: the website editors' CountedField and the shared Select.
 */
import { useTranslation } from 'react-i18next';

import { TextInput } from '@/components/ui/TextInput';
import { CountedField } from '@/features/website/components/staff/CountedField';
import { languageAttributes } from '@/lib/text-direction';
import { guideLevels, guideLimits, guidePickPlaces, type GuidePickPlace } from '@/schemas/guides';

import { guideFieldIdOf } from '../../lib/guideForm';

import type { GuideFieldsProps } from './guideFieldsProps';
import { GuideSelectField } from './GuideSelectField';

/**
 * The problem text under a field, or nothing.
 *
 * @returns the message for TextInput's errorMessage
 */
function useProblemText(problemOf: GuideFieldsProps['problemOf']) {
  const { t } = useTranslation('websiteAdmin');
  return (path: string) => {
    const problem = problemOf(path);
    return problem === null
      ? undefined
      : t(`problems.${problem}`, { defaultValue: t('problems.invalid') });
  };
}

/**
 * The words on the card and the page.
 *
 * @returns the three text fields
 */
function GuideWordsFields({ guide, language, labelOf, problemOf, onChange }: GuideFieldsProps) {
  const { t } = useTranslation('guidesAdmin');
  const text = (path: 'title' | 'summary' | 'subtitle', limit: number, hint?: string) => (
    <CountedField
      id={guideFieldIdOf(path)}
      label={labelOf(path)}
      hint={hint}
      value={guide[path]}
      limit={limit}
      {...languageAttributes(language)}
      serverProblem={problemOf(path)}
      onChange={(value) => onChange({ ...guide, [path]: value })}
    />
  );
  return (
    <>
      {text('title', guideLimits.title)}
      <div className="grid gap-4 md:grid-cols-2">
        {text('summary', guideLimits.summary, t('hints.summary'))}
        {text('subtitle', guideLimits.subtitle, t('hints.subtitle'))}
      </div>
    </>
  );
}

/**
 * The area, level, author, place and minutes.
 *
 * @returns the fields, in a grid
 */
function GuidePlaceFields({ guide, labelOf, problemOf, onChange, choices }: GuideFieldsProps) {
  const { t } = useTranslation('guidesAdmin');
  const problemText = useProblemText(problemOf);
  const choose = { value: '', label: t('choose') };
  const number = (path: 'order' | 'minutes') => (
    <TextInput
      id={guideFieldIdOf(path)}
      type="number"
      min={1}
      label={labelOf(path)}
      value={String(guide[path])}
      errorMessage={problemText(path)}
      onChange={(event) => onChange({ ...guide, [path]: Number(event.target.value) })}
    />
  );
  return (
    <div className="grid gap-4 md:grid-cols-3">
      <GuideSelectField
        id={guideFieldIdOf('area')}
        label={labelOf('area')}
        options={[choose, ...choices.areas]}
        value={guide.area}
        problem={problemOf('area')}
        onChange={(area) => onChange({ ...guide, area })}
      />
      <GuideSelectField
        id={guideFieldIdOf('level')}
        label={labelOf('level')}
        options={guideLevels.map((level) => ({ value: level, label: t(`levels.${level}`) }))}
        value={guide.level}
        problem={problemOf('level')}
        onChange={(level) => onChange({ ...guide, level: level as typeof guide.level })}
      />
      <GuideSelectField
        id={guideFieldIdOf('author')}
        label={labelOf('author')}
        options={[choose, ...choices.authors]}
        value={guide.author}
        problem={problemOf('author')}
        onChange={(author) => onChange({ ...guide, author })}
      />
      {number('order')}
      {number('minutes')}
    </div>
  );
}

/**
 * Where else the app shows the guide (GUIDES-5) and the day it is checked again.
 *
 * @returns the check boxes and the date
 */
function GuideShowingFields({ guide, labelOf, problemOf, onChange }: GuideFieldsProps) {
  const { t } = useTranslation('guidesAdmin');
  const problemText = useProblemText(problemOf);
  const toggle = (place: GuidePickPlace, isOn: boolean) => {
    const others = guide.picks.filter((picked) => picked !== place);
    onChange({ ...guide, picks: isOn ? [...others, place] : others });
  };
  return (
    <div className="grid gap-4 md:grid-cols-2">
      <fieldset className="m-0 flex flex-col gap-2 border-0 p-0">
        <legend className="mb-2 type-body font-semibold text-ink">{labelOf('picks')}</legend>
        {guidePickPlaces.map((place) => (
          <label key={place} className="flex min-h-6 items-center gap-2 text-ink-muted">
            <input
              type="checkbox"
              className="size-5"
              checked={guide.picks.includes(place)}
              onChange={(event) => toggle(place, event.target.checked)}
            />
            {t(`picks.${place}`)}
          </label>
        ))}
      </fieldset>
      <TextInput
        id={guideFieldIdOf('reviewBy')}
        type="date"
        label={labelOf('reviewBy')}
        hint={t('hints.reviewBy')}
        value={guide.reviewBy ?? ''}
        errorMessage={problemText('reviewBy')}
        onChange={(event) => onChange({ ...guide, reviewBy: event.target.value })}
      />
    </div>
  );
}

/**
 * Renders the basics.
 *
 * @returns the fields
 */
export function GuideBasicsFields(props: GuideFieldsProps) {
  return (
    <>
      <GuideWordsFields {...props} />
      <GuidePlaceFields {...props} />
      <GuideShowingFields {...props} />
    </>
  );
}

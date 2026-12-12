/**
 * GuideAreaForm: one guide area (board A12), or the Guides home page's own title and line when its
 * address is "home" (story GUIDES-4).
 *
 * Who shows it: GuideEditorPanel. What it calls: the editor state's act() through GuideActions.
 */
import { useTranslation } from 'react-i18next';

import { TextInput } from '@/components/ui/TextInput';
import { AddressField } from '@/features/website/components/staff/AddressField';
import { CountedField } from '@/features/website/components/staff/CountedField';
import { SearchFieldsBox } from '@/features/website/components/staff/SearchFieldsBox';
import { problemAt } from '@/features/website/lib/fieldProblems';
import { languageAttributes } from '@/lib/text-direction';
import { guideAreaIcons, guideAreaLimits, type GuideAreaContent } from '@/schemas/guides';

import { newestContentOf } from '../../lib/guideEditorLists';
import { guideAreaFormOf, guideFieldIdOf, guideFieldLabelOf } from '../../lib/guideForm';

import { GuideActions } from './GuideActions';
import { GuideSelectField } from './GuideSelectField';
import { useGuideEntryForm, type GuideEntryFormProps } from './useGuideEntryForm';

/** What the area's own fields need. */
interface AreaFieldsProps {
  area: GuideAreaContent;
  language: string;
  labelOf: (path: string) => string;
  problemOf: (path: string) => string | null;
  onChange: (next: GuideAreaContent) => void;
}

/**
 * The icon on the area's card on the Guides home (board A11): the one chosen for the launch area,
 * or one of the six staff pick (NEWLOOK-4d; areaIconOf in guidesHome.ts reads it).
 *
 * @returns the drop-down
 */
function AreaIconField({
  area,
  labelOf,
  onChange,
}: Omit<AreaFieldsProps, 'language' | 'problemOf'>) {
  const { t } = useTranslation('guidesAdmin');
  // "auto" stands for no pick, so the Guides home chooses by the area's address.
  const options = [
    { value: 'auto', label: t('areaIcons.auto') },
    ...guideAreaIcons.map((icon) => ({ value: icon, label: t(`areaIcons.${icon}`) })),
  ];
  return (
    <div className="w-[280px]">
      <GuideSelectField
        id={guideFieldIdOf('icon')}
        label={labelOf('icon')}
        options={options}
        value={area.icon ?? 'auto'}
        problem={null}
        onChange={(value) => {
          const icon = guideAreaIcons.find((candidate) => candidate === value);
          onChange({ ...area, icon });
        }}
      />
    </div>
  );
}

/**
 * The area's title, line, icon and place among the areas.
 *
 * @returns the fields
 */
function AreaFields({ area, language, labelOf, problemOf, onChange }: AreaFieldsProps) {
  const { t } = useTranslation('websiteAdmin');
  const orderProblem = problemOf('order');
  return (
    <>
      {(['title', 'summary'] as const).map((path) => (
        <CountedField
          key={path}
          id={guideFieldIdOf(path)}
          label={labelOf(path)}
          value={area[path]}
          limit={guideAreaLimits[path]}
          isMultiline={path === 'summary'}
          rows={3}
          {...languageAttributes(language)}
          serverProblem={problemOf(path)}
          onChange={(value) => onChange({ ...area, [path]: value })}
        />
      ))}
      <AreaIconField area={area} labelOf={labelOf} onChange={onChange} />
      <div className="w-[200px]">
        <TextInput
          id={guideFieldIdOf('order')}
          type="number"
          min={1}
          label={labelOf('order')}
          value={String(area.order)}
          errorMessage={orderProblem === null ? undefined : t(`problems.${orderProblem}`)}
          onChange={(event) => onChange({ ...area, order: Number(event.target.value) })}
        />
      </div>
    </>
  );
}

/**
 * Renders the form.
 *
 * @returns the fields and the actions
 */
export function GuideAreaForm(props: GuideEntryFormProps) {
  const { t } = useTranslation('guidesAdmin');
  const { entry, language, today, state, mayPublish } = props;
  const form = useGuideEntryForm(props, guideAreaFormOf(newestContentOf(entry)));
  const area = form.values;
  const labelOf = (path: string) => guideFieldLabelOf(t, path);
  const problemOf = (path: string) => problemAt(state.failure, path);
  return (
    <div className="flex flex-col gap-4">
      <p className="m-0 type-body text-ink-muted">{t('hints.areaHome')}</p>
      {entry === null && (
        <AddressField
          id={guideFieldIdOf('address')}
          label={t('fields.address')}
          hint={t('addressHint')}
          value={form.address}
          onChange={form.setAddress}
        />
      )}
      <AreaFields
        area={area}
        language={language}
        labelOf={labelOf}
        problemOf={problemOf}
        onChange={form.setValues}
      />
      <SearchFieldsBox
        idPrefix="guide-field"
        search={area.search}
        language={language}
        problemOf={problemOf}
        onChange={(search) => form.setValues({ ...area, search })}
      />
      <GuideActions
        draft={form.draftOf(area)}
        entry={entry}
        isChanged={form.isChanged}
        onShowFromChange={form.setShowFrom}
        today={today}
        state={state}
        mayPublish={mayPublish}
        labelOf={labelOf}
        onAct={form.run}
      />
    </div>
  );
}

/**
 * GuideAuthorForm: one guide author (board A15): the team member credited on guides, with a name,
 * a role and a short bio, never a photo (story GUIDES-4).
 *
 * Who shows it: GuideEditorPanel. What it calls: the editor state's act() through GuideActions.
 */
import { useTranslation } from 'react-i18next';

import { AddressField } from '@/features/website/components/staff/AddressField';
import { CountedField } from '@/features/website/components/staff/CountedField';
import { problemAt } from '@/features/website/lib/fieldProblems';
import { languageAttributes } from '@/lib/text-direction';
import { guideAuthorLimits } from '@/schemas/guides';

import { newestContentOf } from '../../lib/guideEditorLists';
import { guideAuthorFormOf, guideFieldIdOf, guideFieldLabelOf } from '../../lib/guideForm';

import { GuideActions } from './GuideActions';
import { useGuideEntryForm, type GuideEntryFormProps } from './useGuideEntryForm';

/**
 * Renders the form.
 *
 * @returns the fields and the actions
 */
export function GuideAuthorForm(props: GuideEntryFormProps) {
  const { t } = useTranslation('guidesAdmin');
  const { entry, language, today, state, mayPublish } = props;
  const form = useGuideEntryForm(props, guideAuthorFormOf(newestContentOf(entry)));
  const author = form.values;
  const labelOf = (path: string) => guideFieldLabelOf(t, path);
  return (
    <div className="flex flex-col gap-4">
      {entry === null && (
        <AddressField
          id={guideFieldIdOf('address')}
          label={t('fields.address')}
          hint={t('addressHint')}
          value={form.address}
          onChange={form.setAddress}
        />
      )}
      {(['name', 'role', 'bio'] as const).map((path) => (
        <CountedField
          key={path}
          id={guideFieldIdOf(path)}
          label={labelOf(path)}
          value={author[path]}
          limit={guideAuthorLimits[path]}
          isMultiline={path === 'bio'}
          rows={4}
          {...languageAttributes(language)}
          serverProblem={problemAt(state.failure, path)}
          onChange={(value) => form.setValues({ ...author, [path]: value })}
        />
      ))}
      <GuideActions
        draft={form.draftOf(author)}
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

/**
 * GuideForm: one writing guide being written, in one language (story GUIDES-4; staff board S11).
 *
 * A web address (only for a new guide; it never changes once used), the basics, the intro and
 * steps, the classic example, Try it and the next guides, the search and share fields, then the
 * actions. Links to our own pages are checked when publishing; a broken one is named.
 * Who shows it: GuideEditorPanel. What it calls: the editor state's act() through GuideActions.
 */
import { useTranslation } from 'react-i18next';

import { AddressField } from '@/features/website/components/staff/AddressField';
import { SearchFieldsBox } from '@/features/website/components/staff/SearchFieldsBox';
import { problemAt } from '@/features/website/lib/fieldProblems';

import { newestContentOf } from '../../lib/guideEditorLists';
import {
  guideContentToSave,
  guideFieldIdOf,
  guideFieldLabelOf,
  guideFormOf,
} from '../../lib/guideForm';

import { GuideActions } from './GuideActions';
import { GuideBasicsFields } from './GuideBasicsFields';
import { GuideExtrasFields } from './GuideExtrasFields';
import type { GuideChoices } from './guideFieldsProps';
import { GuideStepsFields } from './GuideStepsFields';
import { useGuideEntryForm, type GuideEntryFormProps } from './useGuideEntryForm';

/** What the form needs: the panel's props and the drop-downs' choices. */
interface GuideFormProps extends GuideEntryFormProps {
  choices: GuideChoices;
}

/**
 * Renders the form.
 *
 * @returns the fields and the actions
 */
export function GuideForm(props: GuideFormProps) {
  const { t } = useTranslation('guidesAdmin');
  const { entry, language, today, state, mayPublish, choices } = props;
  const form = useGuideEntryForm(props, guideFormOf(newestContentOf(entry)));
  const guide = form.values;
  const fieldProps = {
    guide,
    language,
    labelOf: (path: string) => guideFieldLabelOf(t, path),
    problemOf: (path: string) => problemAt(state.failure, path),
    onChange: form.setValues,
    choices,
  };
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
      <GuideBasicsFields {...fieldProps} />
      <GuideStepsFields {...fieldProps} />
      <GuideExtrasFields {...fieldProps} />
      {/* The search and share fields (S1-E11-37): empty ones use the title and card line. */}
      <SearchFieldsBox
        idPrefix="guide-field"
        search={guide.search}
        language={language}
        problemOf={fieldProps.problemOf}
        onChange={(search) => form.setValues({ ...guide, search })}
      />
      <GuideActions
        draft={form.draftOf(guideContentToSave(guide))}
        entry={entry}
        isChanged={form.isChanged}
        onShowFromChange={form.setShowFrom}
        today={today}
        state={state}
        mayPublish={mayPublish}
        labelOf={fieldProps.labelOf}
        onAct={form.run}
      />
    </div>
  );
}

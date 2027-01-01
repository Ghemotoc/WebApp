/**
 * GuideForm: one writing guide being written, in one language (story GUIDES-4; staff board S11).
 *
 * A web address (only for a new guide; it never changes once used), the basics, the intro and
 * steps with their visual blocks (S1-E11-125), the classic example, Try it and the next guides, the
 * search and share fields, then the actions. Links to our own pages are checked when publishing; a broken one is named.
 * Who shows it: GuideEditorPanel. What it calls: the editor state's act() through GuideActions.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { AddressField } from '@/features/website/components/staff/AddressField';
import { SearchFieldsBox } from '@/features/website/components/staff/SearchFieldsBox';
import { mainContentLanguage } from '@/features/website/hooks/useInterfaceLanguages';
import { problemAt } from '@/features/website/lib/fieldProblems';

import { newestContentOf } from '../../lib/guideEditorLists';
import {
  guideContentToSave,
  guideFieldIdOf,
  guideFieldLabelOf,
  guideFormOf,
  phraseAt,
} from '../../lib/guideForm';
import { laidOverEnglish } from '../../lib/guideTranslation';

import { GuideActions } from './GuideActions';
import { GuideBasicsFields } from './GuideBasicsFields';
import { GuideExtrasFields } from './GuideExtrasFields';
import type { GuideChoices } from './guideFieldsProps';
import { GuidePictureFields } from './GuidePictureFields';
import { GuideStepsFields } from './GuideStepsFields';
import { useGuideEntryForm, type GuideEntryFormProps } from './useGuideEntryForm';

/** What the form needs: the panel's props and the drop-downs' choices. */
interface GuideFormProps extends GuideEntryFormProps {
  choices: GuideChoices;
  /** The content of the English guide, for another language; undefined when there is none. */
  englishContent: unknown;
}

/**
 * The values the form starts from: the newest version, and for another language laid over the English
 * guide, so its steps and blocks are always the English ones (S1-E11-125).
 *
 * @returns the values, the English guide and whether the values differ from the stored ones
 */
function startOf({ entry, language, englishContent }: GuideFormProps) {
  const stored = guideFormOf(newestContentOf(entry));
  const isTranslation = language !== mainContentLanguage && englishContent !== undefined;
  const englishGuide = isTranslation ? guideFormOf(englishContent) : null;
  const values = laidOverEnglish(stored, englishGuide);
  const isChanged =
    JSON.stringify(guideContentToSave(values)) !== JSON.stringify(guideContentToSave(stored));
  return { values, englishGuide, isChanged };
}

/**
 * Renders the form.
 *
 * @returns the fields and the actions
 */
export function GuideForm(props: GuideFormProps) {
  const { t } = useTranslation('guidesAdmin');
  const { entry, language, today, state, mayPublish, choices } = props;
  const [start] = useState(() => startOf(props));
  const form = useGuideEntryForm(props, start.values, start.isChanged);
  const guide = form.values;
  /** The label of a field to fix; a marked phrase is named itself, so it is easy to find. */
  const problemLabelOf = (path: string) => {
    const phrase = phraseAt(guide, path);
    const label = guideFieldLabelOf(t, path);
    return phrase === '' ? label : `${label} “${phrase}”`;
  };
  const fieldProps = {
    guide,
    language,
    labelOf: (path: string) => guideFieldLabelOf(t, path),
    problemOf: (path: string) => problemAt(state.failure, path),
    onChange: form.setValues,
    choices,
    englishGuide: start.englishGuide,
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
      <GuidePictureFields {...fieldProps} />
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
        labelOf={problemLabelOf}
        onAct={form.run}
      />
    </div>
  );
}

/**
 * ForumNameFields: a forum's name, description and posting hint in one language, on the staff form
 * (bundle FORUMS-1, part a; the hint since F04, shown under "First post" on New thread). Each field
 * says what the database refused ("ro:empty").
 *
 * Who shows it: ForumForm, once per language. It calls nothing.
 */
import { useTranslation } from 'react-i18next';

import { TextInput } from '@/components/ui/TextInput';

import type { ForumName } from '../../api/forumAdmin';
import { languageAttributes } from '@/lib/text-direction';

/** What the fields need. */
interface ForumNameFieldsProps {
  /** The form's key, so ids stay unique when two forms are open. */
  formKey: string;
  languageCode: string;
  value: ForumName;
  /** The database's problem for this language ("empty", "too_long"), if any. */
  problem: string | undefined;
  onChange: (value: ForumName) => void;
}

/**
 * Renders the three fields.
 *
 * @returns a fieldset-like group with the name, the description and the posting hint
 */
export function ForumNameFields({
  formKey,
  languageCode,
  value,
  problem,
  onChange,
}: ForumNameFieldsProps) {
  const { t } = useTranslation('forumsAdmin');
  const language = t(`languages.${languageCode}`, { defaultValue: languageCode });
  // A description or hint that is too long is marked on that field; anything else on the name.
  const ownFieldProblems = ['description_too_long', 'hint_too_long'];
  const nameProblem =
    problem !== undefined && ownFieldProblems.includes(problem) ? undefined : problem;
  const problemFor = (field: string) => (problem === field ? t(`problems.${problem}`) : undefined);
  return (
    <div className="flex flex-col gap-3">
      <TextInput
        id={`forum-${formKey}-${languageCode}-name`}
        label={t('nameIn', { language })}
        {...languageAttributes(languageCode)}
        value={value.name}
        maxLength={80}
        errorMessage={nameProblem === undefined ? undefined : t(`problems.${nameProblem}`)}
        onChange={(event) => onChange({ ...value, name: event.target.value })}
      />
      <TextInput
        id={`forum-${formKey}-${languageCode}-description`}
        label={t('descriptionIn', { language })}
        {...languageAttributes(languageCode)}
        value={value.description}
        maxLength={200}
        errorMessage={problemFor('description_too_long')}
        onChange={(event) => onChange({ ...value, description: event.target.value })}
      />
      <TextInput
        id={`forum-${formKey}-${languageCode}-hint`}
        label={t('postingHintIn', { language })}
        hint={t('postingHintHint')}
        {...languageAttributes(languageCode)}
        value={value.postingHint}
        maxLength={200}
        errorMessage={problemFor('hint_too_long')}
        onChange={(event) => onChange({ ...value, postingHint: event.target.value })}
      />
    </div>
  );
}

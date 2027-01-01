/**
 * GuideEditorPanel: the guide, area or author being edited: Back, the review box, its form and its
 * versions with Restore (story GUIDES-4; staff board S11).
 *
 * The form starts from the newest version (the draft, then the scheduled one, then the live one)
 * and starts again whenever a save changes the draft, so "changed" always means "since the last
 * save".
 * Who shows it: GuidesStaffPage. What it calls: the forms, GuideReviewBox and VersionHistory.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { VersionHistory } from '@/features/website/components/staff/VersionHistory';

import { titleOfContent } from '../../lib/guideEditorLists';

import { GuideAreaForm } from './GuideAreaForm';
import { GuideAuthorForm } from './GuideAuthorForm';
import type { GuideChoices } from './guideFieldsProps';
import { GuideForm } from './GuideForm';
import { GuideReviewBox } from './GuideReviewBox';
import type { GuideEntryFormProps } from './useGuideEntryForm';

/** What the panel needs. */
export interface GuideEditorPanelProps extends GuideEntryFormProps {
  choices: GuideChoices;
  /** The English guide a translation follows; undefined when there is none (S1-E11-125). */
  englishContent: unknown;
  myUserId: string | null;
  onBack: () => void;
}

/**
 * The form for the entry's kind.
 *
 * @returns the form
 */
function EntryForm(props: GuideEditorPanelProps) {
  const draft = props.entry?.versions.draft;
  // A new key whenever the stored draft changes, so the form starts again from it.
  const formKey = `${props.kind}-${props.entry?.entryKey ?? 'new'}-${draft?.updatedAt ?? 'none'}-${props.language}`;
  if (props.kind === 'guide_area') return <GuideAreaForm key={formKey} {...props} />;
  if (props.kind === 'guide_author') return <GuideAuthorForm key={formKey} {...props} />;
  return <GuideForm key={formKey} {...props} />;
}

/**
 * Renders the panel.
 *
 * @returns the panel
 */
export function GuideEditorPanel(props: GuideEditorPanelProps) {
  const { t } = useTranslation('guidesAdmin');
  const { entry, myUserId, state, onBack } = props;
  return (
    <div className="flex flex-col gap-6">
      <div>
        <Button variant="text" onClick={onBack}>
          {t('back')}
        </Button>
      </div>
      {entry !== null && <GuideReviewBox entry={entry} myUserId={myUserId} state={state} />}
      <EntryForm {...props} />
      {entry !== null && (
        <VersionHistory
          entry={entry.versions}
          state={state}
          describe={(version) => titleOfContent(version.content)}
        />
      )}
    </div>
  );
}

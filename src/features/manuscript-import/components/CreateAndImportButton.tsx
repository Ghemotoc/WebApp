/**
 * CreateAndImportButton: "Create and import a file", beside "Create and write chapter one" on the
 * last step of a new story (story S1-E3-31, board D02i).
 *
 * Who shows it: NewStoryFormFoot. What it calls: onPress, which creates the story and opens
 * ImportManuscriptPage.
 */
import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';

import { useImportTranslation } from '../registerManuscriptImportTranslations';

/**
 * Renders the quiet button.
 *
 * @param props.isDisabled - true while the story is being created
 * @param props.onPress - called on a press
 * @returns the button
 */
export function CreateAndImportButton(props: { isDisabled: boolean; onPress: () => void }) {
  const { t } = useImportTranslation();
  return (
    <Button variant="secondary" disabled={props.isDisabled} onClick={props.onPress}>
      <ActionIcon name="import" size={20} />
      {t('newStory.createAndImport')}
    </Button>
  );
}

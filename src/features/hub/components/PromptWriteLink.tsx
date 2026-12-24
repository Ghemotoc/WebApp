/**
 * PromptWriteLink: "Write from this prompt" on the page /prompts (S1-E11-107).
 *
 * A member goes to the new-story screen with the prompt in sight. A visitor signs up or logs in
 * first and lands on the same screen, with the same prompt.
 * Who shows it: PromptSection. What it calls: useSession and promptWritePath().
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useSession } from '@/features/auth/hooks/useSession';

import { promptWritePath } from '../lib/promptAddresses';
import { useHubTranslation } from '../registerHubTranslations';

/** What the link needs. */
interface PromptWriteLinkProps {
  promptId: string;
  /** The prompt's short name, so a screen reader tells the page's many buttons apart. */
  promptName: string;
  /** True for this week's prompt: the page's one main button. */
  isMain: boolean;
}

/**
 * Renders the link as a button.
 *
 * @returns the link
 */
export function PromptWriteLink({ promptId, promptName, isMain }: PromptWriteLinkProps) {
  const { t } = useHubTranslation();
  const { userId } = useSession();
  return (
    <Link
      to={promptWritePath(promptId, userId !== null)}
      className={buttonClassName({ variant: isMain ? 'primary' : 'secondary' })}
    >
      <ActionIcon name="pen" size={20} />
      <span>
        {t('hub.prompt.write')}
        <span className="sr-only">: {promptName}</span>
      </span>
    </Link>
  );
}

/**
 * SpaceLeaveDialog: "Leave Fantasy writers' circle?", the question the pressed Joined button
 * asks before a member leaves a space (board F08 of the website new look, NEWLOOK-9b).
 *
 * Stay is the main button, so the safe answer is the easy one; Leave is the quiet one. The line
 * says what stays (threads and replies already posted) and how joining again works: asking
 * again in a space that approves each request, at once in an open one.
 * Who shows it: SpaceJoinActions. What it calls: Sheet (centred), ButtonRow and the leave it is
 * given (useMembership → leave_space()).
 */
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Sheet } from '@/components/ui/Sheet';

import type { Space } from '../api/spaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

/** What the dialog needs. */
interface SpaceLeaveDialogProps {
  space: Space;
  isOpen: boolean;
  onClose: () => void;
  /** Leaves the space; the dialog closes first. */
  onLeave: () => void;
  /** True while a leave is being sent, so Leave can't be pressed twice. */
  isLeaving: boolean;
}

/**
 * Renders the dialog.
 *
 * @returns the centred sheet with Stay and Leave
 */
export function SpaceLeaveDialog({
  space,
  isOpen,
  onClose,
  onLeave,
  isLeaving,
}: SpaceLeaveDialogProps) {
  const { t } = useSpacesTranslation();
  const textKey = space.joining === 'approve' ? 'join.leaveTextApprove' : 'join.leaveTextOpen';
  return (
    <Sheet
      isOpen={isOpen}
      onClose={onClose}
      title={t('join.leaveTitle', { name: space.name })}
      placement="centre"
    >
      <div className="flex flex-col gap-4">
        <p className="m-0 type-body">{t(textKey)}</p>
        <ButtonRow>
          <Button onClick={onClose}>{t('join.stay')}</Button>
          <Button
            variant="secondary"
            disabled={isLeaving}
            onClick={() => {
              onClose();
              onLeave();
            }}
          >
            {t('join.leaveConfirm')}
          </Button>
        </ButtonRow>
      </div>
    </Sheet>
  );
}

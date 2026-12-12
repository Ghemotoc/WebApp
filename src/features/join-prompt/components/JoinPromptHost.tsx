/**
 * JoinPromptHost: the join prompt for visitors (board A19) with its timing, for one page view.
 *
 * Who shows it: LazyJoinPromptHost, which AppLayout mounts only for a visitor who isn't logged in.
 * What it calls: useJoinPromptTiming (when to open, how it closed) and JoinPromptDialog.
 */
import { useLocation } from 'react-router';

import { useJoinPromptTiming } from '../hooks/useJoinPromptTiming';

import { JoinPromptDialog } from './JoinPromptDialog';

/**
 * Renders the dialog, closed until the timing opens it.
 *
 * @returns the dialog
 */
export default function JoinPromptHost() {
  const location = useLocation();
  const { isOpen, close } = useJoinPromptTiming(location.pathname);
  return (
    <JoinPromptDialog
      isOpen={isOpen}
      returnPath={`${location.pathname}${location.search}`}
      onClose={close}
    />
  );
}

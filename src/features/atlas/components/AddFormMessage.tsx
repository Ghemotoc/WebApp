/**
 * AddFormMessage: the polite line under a small Atlas "Add" form: a plain error, or the Premium
 * note when the database refused at the free plan's limit (PREMIUM-1; board E44, "Later: a limit,
 * met while adding").
 *
 * Who uses it: AddActForm, AddDetailForm and AddDetailGroupForm. What it calls: Notice and
 * FreeLimitRefusal.
 */
import { Notice } from '@/components/ui/Notice';
import type { FreeLimitKind } from '@/features/premium/api/premium';
import { FreeLimitRefusal } from '@/features/premium/components/FreeLimitRefusal';

/** What the line shows. */
interface AddFormMessageProps {
  /** The plain error, already translated, or null. */
  message: string | null;
  /** True to show the Premium note for the free limit named by kind. */
  isAtFreeLimit: boolean;
  kind: FreeLimitKind;
}

/**
 * Renders the live area with the error or the Premium note.
 *
 * @returns a polite live area, empty when there is nothing to say
 */
export function AddFormMessage({ message, isAtFreeLimit, kind }: AddFormMessageProps) {
  return (
    <div aria-live="polite">
      {message !== null && <Notice tone="error">{message}</Notice>}
      {isAtFreeLimit && <FreeLimitRefusal kind={kind} />}
    </div>
  );
}

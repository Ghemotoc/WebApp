/**
 * DialogCloseButton: the round 44 px corner × of a popup (CALM-9, board E13; the Inbox's delete
 * confirmation, board E16, NEWLOOK-9a). It only closes, so the safe choice is always one press
 * away.
 * Who shows it: DeleteChatDialog. What it calls: the onClose it is given.
 */
/**
 * The corner × of a confirmation popup (boards E13 and E16): closes it, as Escape does.
 *
 * @param props.label - the button's name, for example "Close"
 * @param props.onClose - closes the popup
 * @returns the round 44 px button with a line cross
 */
export function DialogCloseButton({ label, onClose }: { label: string; onClose: () => void }) {
  return (
    <button
      type="button"
      aria-label={label}
      onClick={onClose}
      className="-mt-2 -mr-2 inline-flex size-11 flex-none cursor-pointer items-center justify-center rounded-full text-ink-heading hover:bg-tint"
    >
      <svg
        width="20"
        height="20"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        aria-hidden="true"
      >
        <path d="M18 6 6 18" />
        <path d="m6 6 12 12" />
      </svg>
    </button>
  );
}

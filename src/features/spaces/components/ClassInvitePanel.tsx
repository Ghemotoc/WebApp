/**
 * ClassInvitePanel: the class invite at /class/:code (story S1-E8-11 criterion 5; board
 * G02-ClassInvite, user story 8.2; the joining page's card since NEWLOOK-10).
 *
 * Who shows it: JoinClassPage, inside JoinBand's card when the address carries a code; the page's
 * left column shows ClassInviteTitle (its own file).
 * What it shows (board G02): "You're invited to the class space", the line about the class,
 * "Join the class" with "Not now", then the box "What the class sees". The board's school and
 * teacher under the title and "Ms Ionescu invited you" are left out: class_invite_preview() shows
 * only the class's name before joining, so a code can never reveal the school or the teacher
 * (S1-E8-11; docs/board-fixes.md, G8e and BOOKS-8).
 * A signed-out visitor gets Join free and Log in (open sign-up, Robert, 2 Dec 2026); a pupil whose
 * account isn't ready yet (a parent still to agree) is told they are in and will read once it is.
 * An ended or unknown code is said plainly.
 * What it calls: useClassInvitePreview → class_invite_preview(); useJoinClass →
 * join_class_space(); ClassJoinActions.
 */
import { Notice } from '@/components/ui/Notice';

import { useClassInvitePreview, useJoinClass } from '../hooks/useClassSpaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

import { ClassJoinActions } from './ClassJoinActions';

/**
 * What the card says under its heading: checking, ended, unknown, a load error, the "you're in"
 * note, or the line and the buttons.
 *
 * @param props.code - the code from the link
 * @returns the card's body
 */
function InviteBody({ code }: { code: string }) {
  const { t } = useSpacesTranslation();
  const preview = useClassInvitePreview(code);
  const joining = useJoinClass();
  // Step 1: once a pupil who can't read yet has joined, say so (user story 8.2).
  if (joining.joined !== null && !joining.joined.canRead) {
    return <Notice tone="success">{t('joinClass.joinedWaiting')}</Notice>;
  }
  // Step 2: the preview's answer: an error, still checking, ended, unknown or valid.
  if (preview.isError) return <Notice tone="error">{t('joinClass.loadFailed')}</Notice>;
  if (preview.data === undefined)
    return <p className="m-0 text-ink-muted">{t('joinClass.checking')}</p>;
  if (preview.data.status === 'ended') return <Notice tone="info">{t('joinClass.ended')}</Notice>;
  if (preview.data.status === 'unknown')
    return <Notice tone="info">{t('joinClass.unknown')}</Notice>;
  return (
    <>
      <p className="m-0 type-body text-ink">{t('joinClass.invitedBody')}</p>
      <ClassJoinActions code={code} joining={joining} />
    </>
  );
}

/**
 * Renders the invite card's contents.
 *
 * @param props.code - the code from the link
 * @returns the heading, the invite and the "What the class sees" box
 */
export function ClassInvitePanel({ code }: { code: string }) {
  const { t } = useSpacesTranslation();
  return (
    <>
      <h2 className="m-0 type-title text-ink-heading">{t('joinClass.invitedTitle')}</h2>
      <InviteBody code={code} />
      <section
        aria-labelledby="class-invite-seen"
        className="flex flex-col gap-1 rounded-field bg-surface px-5 py-4"
      >
        <h3 id="class-invite-seen" className="m-0 type-label font-semibold text-ink-heading">
          {t('joinClass.seenTitle')}
        </h3>
        <p className="m-0 type-body text-ink">{t('joinClass.seenBody')}</p>
      </section>
    </>
  );
}

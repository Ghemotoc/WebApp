/**
 * SpaceRequestsCard: "Requests to join" for the space's owner and its moderators with the
 * members power, each with Approve and Decline (bundle FORUMS-2, parts a and b; S1-E8-06
 * criterion 3: "the owner approves each request"; S1-E8-07: the members power).
 *
 * The answer is said in a polite live region ("ilinca.r is in."). Someone who turned 16 while
 * waiting can't join an under-16 space any more, so their request is removed and the owner is
 * told why (criterion 6). Only those with the members power see the card; the database checks
 * again. A request may carry a short note from the person asking (bundle 14d IDEAS-3, part d;
 * idea IDEA-20261102-9): it shows under their name, quoted, with its own Report button, so it
 * can be reported like any other text (criterion 2; CLAUDE.md rule 6).
 * Who shows it: SpacePage, for a space where each request is approved, as a card; and
 * SpaceMembersPage as board F11's plain "Waiting to join" section (bundle BOOKS-7, isPlain).
 * What it calls: useJoinRequests → space_join_requests(); useDecideJoinRequest →
 * decide_space_join_request().
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import type { ForumPerson } from '@/features/forums/api/forumThreads';
import { threadDay } from '@/features/forums/lib/forumDates';
import { nameOf } from '@/features/forums/lib/forumPeople';
import { ReportButton } from '@/features/reporting/components/ReportButton';

import type { JoinRequestOutcome, Space, SpaceJoinNote, SpaceJoinRequest } from '../api/spaces';
import { useDecideJoinRequest, useJoinRequests } from '../hooks/useSpaces';
import { spaceFailureText } from '../lib/spaceFailures';
import { useSpacesTranslation } from '../registerSpacesTranslations';
import { errorShownByHook } from '@/lib/errorShownByHook';

/** The words for each outcome. */
const outcomeKeys: Record<JoinRequestOutcome, string> = {
  approved: 'requests.approved',
  declined: 'requests.declined',
  age_changed: 'requests.ageChanged',
};

/**
 * The note sent with a request, quoted, with its Report button.
 *
 * @param props.note - the note
 * @param props.name - who sent it, for the labels
 * @returns the quote and the button
 */
function RequestNote({ note, name }: { note: SpaceJoinNote; name: string }) {
  const { t } = useSpacesTranslation();
  return (
    <div className="flex flex-col items-start gap-1">
      <blockquote
        aria-label={t('requests.noteLabel', { name })}
        className="member-words m-0 rounded-field bg-tint px-3 py-2 type-body break-words whitespace-pre-line text-ink-muted"
      >
        {note.text}
      </blockquote>
      <ReportButton
        itemType="space_join_note"
        itemReference={note.id}
        itemLabel={t('requests.noteReportLabel', { name })}
      />
    </div>
  );
}

/**
 * One request: the person, when they asked, and the two buttons.
 *
 * @returns a list item
 */
function RequestRow({
  request,
  onDecide,
  isRunning,
}: {
  request: SpaceJoinRequest;
  onDecide: (person: ForumPerson, approve: boolean) => void;
  isRunning: boolean;
}) {
  const { t, i18n } = useSpacesTranslation();
  const name = nameOf(request.person, t('row.ownerDeleted'));
  return (
    <li className="flex flex-col gap-2 border-b border-border py-3 last:border-b-0">
      <span className="type-body font-semibold break-words text-ink-heading">{name}</span>
      <span className="type-meta text-ink-muted">
        {t('requests.asked', { date: threadDay(request.requestedAt, i18n.language) })}
      </span>
      {request.note !== null && <RequestNote note={request.note} name={name} />}
      <div className="flex flex-wrap gap-2">
        <Button
          aria-label={t('requests.approveLabel', { name })}
          disabled={isRunning}
          onClick={() => onDecide(request.person, true)}
        >
          {t('requests.approve')}
        </Button>
        <Button
          variant="secondary"
          aria-label={t('requests.declineLabel', { name })}
          disabled={isRunning}
          onClick={() => onDecide(request.person, false)}
        >
          {t('requests.decline')}
        </Button>
      </div>
    </li>
  );
}

/**
 * The section's heading: "Requests to join" on the card, or board F11's "Waiting to join" with
 * the count line under it.
 *
 * @param props.isPlain - true on the members page
 * @param props.count - how many requests wait, or null while loading
 * @returns the heading, and the count line on the members page
 */
function RequestsHeading({ isPlain, count }: { isPlain: boolean; count: number | null }) {
  const { t } = useSpacesTranslation();
  if (!isPlain) {
    return (
      <h2
        id="space-requests-heading"
        className="m-0 font-heading type-subheading font-bold text-ink-heading"
      >
        {t('requests.title')}
      </h2>
    );
  }
  return (
    <div className="flex flex-col gap-1">
      <h2
        id="space-requests-heading"
        className="m-0 font-heading type-heading font-bold text-ink-heading"
      >
        {t('requests.waitingTitle')}
      </h2>
      {count !== null && (
        <p className="m-0 type-meta text-ink-muted">{t('requests.waitingIntro', { count })}</p>
      )}
    </div>
  );
}

/**
 * The requests, or "No requests" once they are read.
 *
 * @param props.requests - the requests, or null while loading
 * @param props.onDecide - sends an answer
 * @param props.isRunning - whether an answer is being sent
 * @returns the list or the note
 */
function RequestsList({
  requests,
  onDecide,
  isRunning,
}: {
  requests: SpaceJoinRequest[] | null;
  onDecide: (person: ForumPerson, approve: boolean) => void;
  isRunning: boolean;
}) {
  const { t } = useSpacesTranslation();
  if (requests === null) return null;
  if (requests.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{t('requests.none')}</p>;
  }
  return (
    <ul className="m-0 list-none p-0">
      {requests.map((request) => (
        <RequestRow
          key={request.person?.handle ?? request.requestedAt}
          request={request}
          onDecide={onDecide}
          isRunning={isRunning}
        />
      ))}
    </ul>
  );
}

/** The section's look: a card on the space's page, plain on the members page (board F11). */
const sectionClasses = {
  card: 'flex flex-col gap-2 rounded-card border border-border bg-surface px-6 py-4',
  // Board F11 (NEWLOOK-9b): a box of the settings layout, as SettingsBox.
  plain: 'flex min-w-0 scroll-mt-6 flex-col gap-4 rounded-card bg-surface px-6 py-6',
};

/**
 * Renders the card.
 *
 * @param props.space - the space
 * @param props.isPlain - true for board F11's plain section with its count line
 * @returns the section with the requests, or nothing without the members power
 */
export function SpaceRequestsCard({ space, isPlain = false }: { space: Space; isPlain?: boolean }) {
  const { t } = useSpacesTranslation();
  const mayDecide = space.viewer.powers.includes('members');
  const requests = useJoinRequests(space.slug, mayDecide);
  const deciding = useDecideJoinRequest(space.slug);
  const [lastName, setLastName] = useState('');
  if (!mayDecide) return null;

  /** Sends the owner's answer and remembers whose it was, for the message. */
  function decide(person: ForumPerson, approve: boolean) {
    if (person === null) return;
    setLastName(person.displayName);
    void deciding.run({ handle: person.handle, approve }).catch(errorShownByHook);
  }

  const list = requests.data ?? [];
  return (
    <section
      id="join-requests"
      aria-labelledby="space-requests-heading"
      className={isPlain ? sectionClasses.plain : sectionClasses.card}
    >
      <RequestsHeading isPlain={isPlain} count={requests.isSuccess ? list.length : null} />
      <p aria-live="polite" className="m-0 type-body text-ink-muted">
        {deciding.outcome !== null && t(outcomeKeys[deciding.outcome], { name: lastName })}
      </p>
      {requests.isError && <Notice tone="error">{t('requests.loadFailed')}</Notice>}
      {deciding.failure !== null && (
        <Notice tone="error">{t(...spaceFailureText(deciding.failure))}</Notice>
      )}
      <RequestsList
        requests={requests.isSuccess ? list : null}
        onDecide={decide}
        isRunning={deciding.isRunning}
      />
    </section>
  );
}

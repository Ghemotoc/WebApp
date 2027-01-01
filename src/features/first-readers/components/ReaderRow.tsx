/**
 * ReaderRow and WhoReadsHeading: one person in "Who reads it" and the heading over the list (story
 * S1-E3-24, boards D21 and D21b).
 *
 * Who shows them: StartSharing and SharedChapter. What they call: PersonAvatar.
 */
import type { ReactNode, Ref } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';

import type { FirstReaderPerson } from '../api/firstReaders';
import { useFirstReadersTranslation } from '../registerFirstReadersTranslations';

/** What a row needs. */
export interface ReaderRowProps {
  person: FirstReaderPerson;
  /** The line under the name: how they get the chapter, or where they stand. */
  meta: ReactNode;
  /** Takes the person off the list; left out when there is nothing to take off. */
  onRemove?: () => void;
  isBusy?: boolean;
  /** An extra button before Remove, such as Open answers. */
  children?: ReactNode;
}

/**
 * Renders the row.
 *
 * @returns a list item with the person, the line and the buttons
 */
export function ReaderRow({ person, meta, onRemove, isBusy = false, children }: ReaderRowProps) {
  const { t } = useFirstReadersTranslation();
  return (
    <li className="flex flex-wrap items-center gap-x-4 gap-y-2 border-b border-border py-4">
      <PersonAvatar name={person.displayName} handle={person.handle} />
      <div className="min-w-0 flex-1 basis-40">
        <Link
          to={`/u/${encodeURIComponent(person.handle)}`}
          className="type-label font-semibold wrap-anywhere text-ink-heading"
        >
          {person.displayName}
        </Link>
        <p className="m-0 type-meta wrap-anywhere text-ink-muted">{meta}</p>
      </div>
      {children}
      {onRemove !== undefined && (
        <Button
          variant="text"
          disabled={isBusy}
          aria-label={t('who.removeName', { name: person.displayName })}
          onClick={onRemove}
        >
          {t('who.remove')}
        </Button>
      )}
    </li>
  );
}

/**
 * Renders "Who reads it 3 of 5". The number is read out when it changes, so someone who can't see
 * the list hears that a person was added or removed.
 *
 * @param props.headingRef - the heading, so the focus can go there when a row leaves the list
 * @returns the heading and the number
 */
export function WhoReadsHeading({
  count,
  limit,
  headingRef,
}: {
  count: number;
  limit: number;
  headingRef: Ref<HTMLHeadingElement>;
}) {
  const { t } = useFirstReadersTranslation();
  return (
    <div className="flex flex-wrap items-baseline gap-x-3">
      <h2
        id="first-readers-who"
        ref={headingRef}
        tabIndex={-1}
        className="m-0 type-heading text-ink-heading"
      >
        {t('who.heading')}
      </h2>
      <span aria-live="polite" className="type-meta text-ink-muted">
        {t('who.count', { count, limit })}
      </span>
    </div>
  );
}

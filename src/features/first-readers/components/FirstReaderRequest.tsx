/**
 * FirstReaderRequest: "Read a chapter before it is published?" (story S1-E3-24, board D21c). A
 * reader who doesn't follow the writer sees who asks, the story's title and its rating, then says
 * Read or No thanks; the chapter itself comes only after Read.
 *
 * Who shows it: InboxFirstReaderRequest (the panel beside the Inbox's list) and FirstReadingPage,
 * for someone who opens the address before answering. What it calls: useFirstReading's run().
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { LabelRows } from '@/components/ui/LabelRows';
import { Notice } from '@/components/ui/Notice';
import { useMyNames } from '@/features/account/hooks/useMyNames';

import type { FirstReading } from '../api/firstReading';
import type { FirstReadingState } from '../hooks/useFirstReading';
import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

/** What the request needs. */
export interface FirstReaderRequestProps {
  item: FirstReading;
  state: FirstReadingState;
  /** The heading's level: h2 in the Inbox's panel, h1 on a page of its own. */
  headingLevel: 'h1' | 'h2';
  /** Called once Read is saved. */
  onRead: () => void;
  /** Called once No thanks is saved. */
  onDeclined: () => void;
}

/** What saying Read means, each line with a tick. */
function WhatHappens({ item }: { item: FirstReading }) {
  const { t } = useFirstReadingTranslation();
  const { names } = useMyNames();
  const lines = [
    t('request.opens'),
    t('request.onlyWriter', { name: item.writer.displayName, handle: names?.handle ?? '' }),
    t('request.canStop'),
  ];
  return (
    <ul className="m-0 flex list-none flex-col gap-3 p-0">
      {lines.map((line) => (
        <li key={line} className="flex gap-3 type-body text-ink">
          <CheckIcon size={18} className="mt-1 flex-none text-ink-heading" />
          <span className="min-w-0 wrap-anywhere">{line}</span>
        </li>
      ))}
    </ul>
  );
}

/** The writer, the story and its rating: everything the reader learns before Read. */
function RequestFacts({ item }: { item: FirstReading }) {
  const { t } = useFirstReadingTranslation();
  // The rating's name lives with the writing words, which every page has.
  const writing = useTranslation('writing');
  const rows = [
    { label: t('request.writer'), value: `@${item.writer.handle}` },
    { label: t('request.story'), value: item.storyTitle ?? '' },
  ];
  if (item.rating !== null) {
    rows.push({ label: t('request.rating'), value: writing.t(`rating.${item.rating}`) });
  }
  return <LabelRows rows={rows} />;
}

/**
 * Renders the request.
 *
 * @returns the heading, the facts, what happens and the two buttons
 */
export function FirstReaderRequest(props: FirstReaderRequestProps) {
  const { item, state, headingLevel: Heading } = props;
  const { t } = useFirstReadingTranslation();
  const [hasFailed, setHasFailed] = useState(false);

  /** Saves the choice, then lets the screen around it go on. */
  async function choose(kind: 'read' | 'decline', onDone: () => void) {
    setHasFailed(false);
    const problem = await state.run({ kind });
    if (problem === null) onDone();
    else setHasFailed(true);
  }

  return (
    <div className="flex max-w-[640px] flex-col gap-6">
      <Heading className="m-0 type-heading text-ink-heading">{t('request.heading')}</Heading>
      <RequestFacts item={item} />
      <WhatHappens item={item} />
      {hasFailed && <Notice tone="error">{t('problems.failed')}</Notice>}
      <ButtonRow>
        <Button disabled={state.isBusy} onClick={() => void choose('read', props.onRead)}>
          {t('request.read')}
        </Button>
        <Button
          variant="secondary"
          disabled={state.isBusy}
          onClick={() => void choose('decline', props.onDeclined)}
        >
          {t('request.no')}
        </Button>
      </ButtonRow>
      <p className="m-0 type-meta text-ink-muted">
        {t('request.afterNo', { name: item.writer.displayName })}
      </p>
    </div>
  );
}

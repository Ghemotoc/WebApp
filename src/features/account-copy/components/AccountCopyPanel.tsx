/**
 * AccountCopyPanel: the download itself: how long the link works, the button, and how it went
 * (S1-E13-10).
 *
 * Who shows it: AccountCopyPage, while the link still opens. What it calls: make() from
 * useAccountCopy(). Nothing downloads before the press, because mail scanners open links by themselves.
 */
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { formatLocalDateTime } from '@/lib/local-time';

import type { AccountCopyLink } from '../api/accountCopy';
import type { useAccountCopy } from '../hooks/useAccountCopy';
import { useAccountCopyTranslation } from '../registerAccountCopyTranslations';

import { LeftOutItems } from './LeftOutItems';

/** useAccountCopy's result. */
type CopyState = ReturnType<typeof useAccountCopy>;

/**
 * How long the link works: its days before the first press, its hour after it.
 *
 * @returns the line, or nothing when the page was opened again inside the hour
 */
function WorksUntil({ link, state }: { link: AccountCopyLink; state: CopyState }) {
  const { t, i18n } = useAccountCopyTranslation();
  const timeText = (isoTime: string) => formatLocalDateTime(new Date(isoTime), i18n.language);
  const openUntil = state.made?.openUntil ?? null;
  if (openUntil !== null) {
    return <p className="m-0 text-ink">{t('openUntil', { time: timeText(openUntil) })}</p>;
  }
  if (link.state !== 'ready') return null;
  return (
    <p className="m-0 text-ink">
      {t('until', { time: timeText(link.expiresAt), minutes: link.hours * 60 })}
    </p>
  );
}

/**
 * Renders the panel.
 *
 * @returns what the file holds, until when, the button and its result
 */
export function AccountCopyPanel({ link, state }: { link: AccountCopyLink; state: CopyState }) {
  const { t } = useAccountCopyTranslation();
  const isDone = state.made?.outcome === 'ok' && !state.isMaking;
  return (
    <>
      <p className="m-0 text-ink-muted">{t('readyBody')}</p>
      <WorksUntil link={link} state={state} />
      <Button className="self-start" disabled={state.isMaking} onClick={state.make}>
        {t(isDone ? 'again' : 'download')}
      </Button>
      <div role="status">
        {state.isMaking && <Notice tone="info">{t('making')}</Notice>}
        {isDone && <Notice tone="success">{t('done')}</Notice>}
      </div>
      {state.makeFailed && <Notice tone="error">{t('failed')}</Notice>}
      <LeftOutItems items={link.leftOut} />
    </>
  );
}

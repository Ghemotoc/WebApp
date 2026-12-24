/**
 * AccountCopyPage: where a banned person downloads a copy of their data (S1-E13-10; GDPR art. 15 and
 * 20; Laura, LEGAL, and Vera, PRIVACY, 23 Dec 2026).
 *
 * Who shows it: the router, at /account-copy. The link in our email is /account-copy#<token>: the token
 * sits after "#", so it never reaches a server log or a Referer header.
 * What it shows, from useAccountCopy(token): the download (AccountCopyPanel), or why the link no longer
 * opens and how to ask for a new one. Works signed out, because a banned person can't sign in. Once the
 * link loads, the page switches to the language the person used; the language menu still changes it.
 */
import { useEffect, useRef, type ReactNode } from 'react';
import { useLocation } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { brand } from '@/config/brand';

import type { AccountCopyLink } from '../api/accountCopy';
import { useAccountCopy } from '../hooks/useAccountCopy';
import { useAccountCopyTranslation } from '../registerAccountCopyTranslations';

import { AccountCopyPanel } from './AccountCopyPanel';

/** useAccountCopy's result, passed down once. */
type CopyState = ReturnType<typeof useAccountCopy>;

/**
 * Switches the page to the person's language once, when the link first loads.
 *
 * @param link - the loaded link, or null and undefined before that
 */
function useLinkLanguage(link: AccountCopyLink | null | undefined) {
  const { i18n } = useAccountCopyTranslation();
  const hasSwitched = useRef(false);
  useEffect(() => {
    if (hasSwitched.current || link === null || link === undefined) return;
    hasSwitched.current = true;
    if (i18n.language !== link.language) void i18n.changeLanguage(link.language);
  }, [link, i18n]);
}

/**
 * The lilac band: the title at the left, the card with its heading and how to get a new link at the
 * right.
 *
 * @param props.heading - the card's heading, also its name for screen readers
 * @returns the band
 */
function CopyCard({ heading, children }: { heading: string; children: ReactNode }) {
  const { t } = useAccountCopyTranslation();
  const card = (
    <>
      <h2 className="m-0 type-title break-words text-ink-heading">{heading}</h2>
      {children}
      <p className="m-0 type-body break-words text-ink-muted">
        {t('newLink', { email: brand.supportEmail })}
      </p>
    </>
  );
  return (
    <JoinBand
      intro={<JoinBandTitle lines={[t('title1'), t('title2')]} lead={t('lead')} />}
      card={card}
      cardLabel={heading}
    />
  );
}

/**
 * Picks what the page shows.
 *
 * @returns the card, a wait or an error
 */
function CopyBody({ state }: { state: CopyState }) {
  const { t } = useAccountCopyTranslation();
  const { link } = state;
  if (state.loadFailed || link === undefined) {
    return (
      <PageContainer className="pt-12 pb-6">
        {state.loadFailed ? (
          <Notice tone="error">{t('loadFailed')}</Notice>
        ) : (
          <p className="m-0 text-ink-muted">{t('loading')}</p>
        )}
      </PageContainer>
    );
  }
  // A link that is gone, used or expired says so; anything else still opens.
  const closed = link === null ? 'gone' : link.state;
  if (link === null || closed === 'used' || closed === 'expired') {
    return (
      <CopyCard heading={t(`${closed}Heading`)}>
        <p className="m-0 text-ink-muted">{t(`${closed}Body`)}</p>
      </CopyCard>
    );
  }
  return (
    <CopyCard heading={t('readyHeading')}>
      <AccountCopyPanel link={link} state={state} />
    </CopyCard>
  );
}

/**
 * Renders the page.
 *
 * @returns the data copy screen
 */
export function AccountCopyPage() {
  const { t } = useAccountCopyTranslation();
  const token = useLocation().hash.replace(/^#/, '');
  const state = useAccountCopy(token);
  useLinkLanguage(state.link);
  return (
    <>
      <title>{t('documentTitle', { productName: brand.productName })}</title>
      <CopyBody state={state} />
    </>
  );
}

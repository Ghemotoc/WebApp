/**
 * DataRequestParentPage: the page a parent or guardian opens from our email about their child's
 * data request (bundle ADMIN-2, part c3; story S1-E11-09 criterion 5 and "for a parent, a
 * one-time link to the checked email address").
 *
 * Who shows it: the router, at /data-request/parent. The link is /data-request/parent#<token>:
 * the token sits after "#", so it never reaches a server log or a Referer header.
 * What it shows, from useParentLink(token):
 * - a check link: "Did you ask for @handle's data?" and the answer (ParentCheckPanel);
 * - a copy link: the one-time link to the files (ParentCopyPanel);
 * - a link that no longer works: "This link no longer works".
 * Works signed out. Once the link loads, the page switches to the language the parent agreed in
 * (without saving it anywhere); the language menu still changes it. Plain page: no doodles.
 */
import { useEffect, useRef, type ReactNode } from 'react';
import { Link, useLocation } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { brand } from '@/config/brand';

import type { ParentLink } from '../../api/dataRequestParent';
import { useParentLink } from '../../hooks/useParentLink';
import { useDataRequestsTranslation } from '../../registerDataRequestsTranslations';

import { ParentCheckPanel } from './ParentCheckPanel';
import { ParentCopyPanel } from './ParentCopyPanel';

/** useParentLink's result, passed down once. */
type LinkState = ReturnType<typeof useParentLink>;

/**
 * Switches the page to the parent's language once, when the link first loads.
 *
 * @param link - the loaded link, or null and undefined before that
 */
function useLinkLanguage(link: ParentLink | undefined) {
  const { i18n } = useDataRequestsTranslation();
  const hasSwitched = useRef(false);
  useEffect(() => {
    if (hasSwitched.current || link === null || link === undefined) return;
    hasSwitched.current = true;
    if (i18n.language !== link.language) void i18n.changeLanguage(link.language);
  }, [link, i18n]);
}

/**
 * The page's band: the board's title and lead at the left, the card with its heading and the
 * contact line at the right.
 *
 * @param heading - the card's heading, also the card's name for screen readers
 * @param lead - the line under the title; the general one when left out
 * @returns the band
 */
function ParentCard({
  heading,
  lead,
  children,
}: {
  heading: string;
  lead?: string;
  children: ReactNode;
}) {
  const { t } = useDataRequestsTranslation();
  // Board H14 (NEWLOOK-11): the lilac band, "Was this asked?" at the left and the card at the
  // right. Only one state's card shows at a time, so each draws the whole band.
  const card = (
    <>
      <h2 className="m-0 type-title break-words text-ink-heading">{heading}</h2>
      {children}
      <p className="m-0 type-body text-ink-muted">
        {t('parent.questions')}{' '}
        <Link to="/contact" className="text-link underline hover:text-link-hover">
          {t('parent.contactUs')}
        </Link>
      </p>
    </>
  );
  return (
    <JoinBand
      intro={
        <JoinBandTitle
          lines={[t('parent.band.title1'), t('parent.band.title2')]}
          lead={lead ?? t('parent.band.lead', { productName: brand.productName })}
        />
      }
      card={card}
      cardLabel={heading}
    />
  );
}

/**
 * Picks the card for the link.
 *
 * @returns the card, a wait or an error
 */
function ParentBody({ state }: { state: LinkState }) {
  const { t } = useDataRequestsTranslation();
  const link = state.link;
  if (state.loadFailed) {
    return (
      <PageContainer className="pt-12 pb-6">
        <Notice tone="error">{t('parent.loadFailed')}</Notice>
      </PageContainer>
    );
  }
  if (link === undefined) {
    return (
      <PageContainer className="pt-12 pb-6">
        <p className="m-0 text-ink-muted">{t('parent.loading')}</p>
      </PageContainer>
    );
  }
  if (link === null) {
    return (
      <ParentCard heading={t('parent.goneHeading')}>
        <p className="m-0 text-ink-muted">{t('parent.goneBody')}</p>
      </ParentCard>
    );
  }
  if (link.link === 'check') {
    return (
      <ParentCard
        heading={t('parent.checkHeading', { handle: link.handle })}
        lead={t('parent.band.checkLead', {
          what: t(`parent.what.${link.requestType}`),
          handle: link.handle,
          productName: brand.productName,
        })}
      >
        <ParentCheckPanel
          link={link}
          isAnswering={state.isAnswering}
          answerFailed={state.answerFailed}
          onAnswer={state.answer}
        />
      </ParentCard>
    );
  }
  return (
    <ParentCard heading={t('parent.copyHeading', { handle: link.handle })}>
      <ParentCopyPanel
        link={link}
        isOpening={state.isOpening}
        opened={state.opened}
        openFailed={state.openFailed}
        onOpen={state.open}
        fileAddress={state.fileAddress}
      />
    </ParentCard>
  );
}

/**
 * Renders the page.
 *
 * @returns the parent's data request screen
 */
export function DataRequestParentPage() {
  const { t } = useDataRequestsTranslation();
  const token = useLocation().hash.replace(/^#/, '');
  const state = useParentLink(token);
  useLinkLanguage(state.link);
  return (
    <>
      <title>{t('parent.documentTitle')}</title>
      <ParentBody state={state} />
    </>
  );
}

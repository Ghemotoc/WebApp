/**
 * NoticePage: /report, "Report it.": the one public report form for anyone, with or without an
 * account, and our contact point for authorities' removal orders (story S1-E10-02; DSA art. 11,
 * 12 and 16; Regulation (EU) 2021/784 art. 15). Needs the lawyer's review before launch.
 *
 * Since NEWLOOK-12b it is board J11 on the lilac joining page (JoinBand): at the left the title,
 * the lead, the emergency number and the children's helpline as two notes (SafetyContactNotes,
 * from the database) and the contact-point line for authorities; at the right one card with the
 * form, or "Report received" once it is sent. The old side column ("What happens next", "Have an
 * account?") is gone, as drawn: the card's meta line says what happens next, and the line on
 * contact details with the Privacy notice link stays under it (GDPR art. 13; docs/board-fixes.md).
 * Reached from the footer ("Report a problem") and the legal contact page.
 * Who shows it: the router (loaded when opened). What it calls: useNoticeForm → api/notice.ts →
 * POST /api/notice → server/notice.ts → submit_public_notice().
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { SafetyContactNotes } from '@/features/safety/components/SafetyContactNotes';
import { interfaceLanguageOf } from '@/schemas/interfaceLanguages';

import { useNoticeForm } from '../hooks/useNoticeForm';
import { registerNoticeTranslations } from '../registerNoticeTranslations';

import { NoticeForm } from './NoticeForm';
import { NoticeReceived } from './NoticeReceived';

/**
 * The words at the left: the title and lead, the two phone notes, then the line for authorities
 * in the small meta size (kit `.lgauth`).
 *
 * @returns the band's left column
 */
function NoticeIntro() {
  const { t } = useTranslation('notices');
  return (
    <>
      <JoinBandTitle lines={[t('title')]} lead={t('lead')} />
      <SafetyContactNotes />
      <p className="m-0 type-meta text-ink-muted">{t('contactPoint')}</p>
    </>
  );
}

/**
 * What we keep and for how long, with the Privacy notice (GDPR art. 13), under the card's meta
 * line; the board leaves it out, the transparency rule keeps it.
 *
 * @returns the meta paragraph
 */
function ContactDetailsLine() {
  const { t } = useTranslation('notices');
  return (
    <p className="m-0 type-meta text-ink-muted">
      {t('details.body')}{' '}
      <Link to="/legal/privacy" className="text-link underline">
        {t('details.privacy')}
      </Link>
    </p>
  );
}

/**
 * The card: the form, or "Report received" once sent, then the contact details line.
 *
 * @returns the card's contents
 */
function NoticeCard() {
  const { i18n } = useTranslation();
  const form = useNoticeForm();
  const language = interfaceLanguageOf(i18n.language);
  return (
    <>
      {form.answer !== null && form.sent !== null ? (
        <NoticeReceived
          sent={form.sent}
          answer={form.answer}
          language={language}
          onAgain={form.reset}
        />
      ) : (
        <NoticeForm
          language={language}
          isSending={form.isSending}
          failure={form.failure}
          onSend={form.send}
        />
      )}
      <ContactDetailsLine />
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the report form screen
 */
export function NoticePage() {
  const { i18n } = useTranslation();
  registerNoticeTranslations(i18n);
  const { t } = useTranslation('notices');
  return (
    <>
      <title>{t('documentTitle')}</title>
      <JoinBand intro={<NoticeIntro />} card={<NoticeCard />} cardLabel={t('form.heading')} />
    </>
  );
}

/**
 * MyCertificatesPage: /certificates, "Certificates" (bundle CLASSES, part e; story S1-E8-12
 * criterion 1: "each student gets a certificate under My certificates in their account"; board
 * G15, bundle BOOKS-8, part 8c; the new look, NEWLOOK-10, the kit's .clcl and .cltile).
 *
 * What it shows: every certificate the signed-in member has, newest first, as a list of rows: a
 * 56 px tile in the certificate's colour, the programme as the link, then one meta line with the
 * result, the class (or the product's contest), the teacher and the date, and the code at the
 * right (under the words on a phone). "Check a code" opens the public check. Beside the list from
 * 1200 px, "How certificates work".
 * Who shows it: the router; a certificate notification and Settings link here.
 * What it calls: useMyCertificates() → my_certificates().
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { useSession } from '@/features/auth/hooks/useSession';

import type { MyCertificate } from '../api/certificates';
import { useMyCertificates } from '../hooks/useCertificates';
import { certificateDate, certificateLanguageOf } from '../lib/certificateDate';
import { certificateFrameBackground } from '../lib/certificateLook';
import { useCertificatesTranslation } from '../registerCertificatesTranslations';

/**
 * The facts under a certificate's title: result, class or contest, teacher, date, code, and
 * "Revoked" in red when it was withdrawn (board G15; the word carries the state, not the colour).
 *
 * @param certificate - the certificate
 * @param t - the translate function
 * @param language - the page's certificate language, for the date
 * @returns the facts in reading order
 */
function rowFacts(
  certificate: MyCertificate,
  t: ReturnType<typeof useCertificatesTranslation>['t'],
  language: ReturnType<typeof certificateLanguageOf>,
) {
  const place = certificate.isContest ? t('my.contestPlace') : certificate.className;
  return [
    { text: certificate.isRevoked ? t('my.revoked') : '', kind: 'urgent' as const },
    { text: t(`results.${certificate.result}`), kind: 'state' as const },
    { text: place },
    { text: certificate.isContest ? '' : certificate.teacherName },
    { text: certificateDate(certificate.signedAt, language) },
  ];
}

/**
 * One certificate in the list.
 *
 * @param props.certificate - the certificate
 * @returns the list item
 */
function CertificateRow({ certificate }: { certificate: MyCertificate }) {
  const { t, i18n } = useCertificatesTranslation();
  const language = certificateLanguageOf(i18n.language);
  return (
    <li className="grid grid-cols-[56px_minmax(0,1fr)] items-center gap-4 border-b border-hairline px-1 py-4 sm:grid-cols-[56px_minmax(0,1fr)_auto]">
      {/* The certificate's own colour, as on the sheet (G15's tile); it says nothing on its own. */}
      <span
        aria-hidden="true"
        className="size-14 rounded-field"
        style={{ background: certificateFrameBackground(certificate.look.colour) }}
      />
      <div className="flex min-w-0 flex-col">
        <h2 className="m-0 type-long font-semibold break-words">
          <Link
            to={`/certificates/${certificate.id}`}
            className="text-ink-heading no-underline hover:underline"
          >
            {certificate.programmeName}
            {/* Two certificates can share a programme (a result and Readers' choice, S1-E8-17),
                so a screen reader also hears which one this link opens. */}
            <span className="sr-only">, {t(`results.${certificate.result}`)}</span>
          </Link>
        </h2>
        <MetaLine facts={rowFacts(certificate, t, language)} />
      </div>
      <span className="col-start-2 type-meta font-semibold whitespace-nowrap text-ink-muted sm:col-start-auto">
        {t('my.code', { code: certificate.code })}
      </span>
    </li>
  );
}

/**
 * The list, or its empty and error states.
 *
 * @returns the body for a signed-in member
 */
function MyCertificatesList() {
  const { t } = useCertificatesTranslation();
  const read = useMyCertificates();
  if (read.isError) return <Notice tone="error">{t('my.loadFailed')}</Notice>;
  if (read.data === undefined) return null;
  if (read.data.length === 0) {
    return <p className="m-0 max-w-[34em] type-body text-ink-muted">{t('my.empty')}</p>;
  }
  return (
    <ul
      aria-label={t('my.listLabel')}
      className="m-0 flex list-none flex-col border-t border-hairline p-0"
    >
      {read.data.map((certificate) => (
        <CertificateRow key={certificate.id} certificate={certificate} />
      ))}
    </ul>
  );
}

/**
 * "How certificates work" (board G15, the kit's .lbox and .forules): three short rules.
 *
 * @returns the aside
 */
function HowCertificatesWork() {
  const { t } = useCertificatesTranslation();
  const rules = [t('my.howGiven'), t('my.howPrint'), t('my.howName')];
  return (
    <aside aria-labelledby="how-certificates" className="flex min-w-0 flex-col">
      <section className="flex flex-col gap-3 rounded-card border border-border bg-paper p-5">
        <h2 id="how-certificates" className="m-0 type-subheading text-ink-heading">
          {t('my.howTitle')}
        </h2>
        <ul className="m-0 flex list-disc flex-col gap-2 pl-5 type-body text-ink">
          {rules.map((rule) => (
            <li key={rule}>{rule}</li>
          ))}
        </ul>
      </section>
    </aside>
  );
}

/**
 * Renders the page.
 *
 * @returns the screen
 */
export function MyCertificatesPage() {
  const { t } = useCertificatesTranslation();
  const { userId, isKnown } = useSession();
  return (
    <PageContainer className="py-8">
      <title>{t('my.documentTitle')}</title>
      <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
        <div className="flex min-w-0 flex-col gap-8">
          <header className="flex flex-col items-start gap-3">
            <h1 className="m-0 type-display break-words text-ink-heading">{t('my.title')}</h1>
            <p className="m-0 type-lead text-ink">{t('my.intro')}</p>
            <Link to="/verify" className={buttonClassName({ variant: 'secondary' }, 'mt-2')}>
              {t('my.checkLink')}
            </Link>
          </header>
          {isKnown && userId === null && (
            <p className="m-0 type-body text-ink-muted">
              {t('my.signedOut')}{' '}
              <Link to="/sign-in" className="text-link underline">
                {t('my.logIn')}
              </Link>
            </p>
          )}
          {isKnown && userId !== null && <MyCertificatesList />}
        </div>
        <HowCertificatesWork />
      </div>
    </PageContainer>
  );
}

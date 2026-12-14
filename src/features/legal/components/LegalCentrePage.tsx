/**
 * LegalCentrePage: the Legal centre, screen 7.2 (story S1-E14-01).
 *
 * Who shows it: the router (src/app/router.tsx) for /legal/:documentSlug; /legal goes to the terms.
 * The footer, the sign-up form (S1-E2-01) and Settings (S1-E2-04) link here.
 * What it shows: since NEWLOOK-12b the settings layout of board J08 (SettingsColumns): a side
 * column with the heading "Legal", its meta line and the list of documents, and beside it the
 * chosen document (LegalDocumentView: the status note, each part as a box, then the version
 * history and "Questions or a report?") in the interface language when that text exists. The
 * Contact document adds the helplines for the visitor's country under it.
 * What it calls: useLegalVersions → api/legalDocuments.ts → public.legal_document_versions.
 * Public page: no sign-in needed, and no ads on legal pages (terms, section 6).
 */
import { useTranslation } from 'react-i18next';
import { useParams } from 'react-router';

import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { Button } from '@/components/ui/Button';
import { EmptyState } from '@/components/ui/EmptyState';
import { SafetyContactsBlock } from '@/features/safety/components/SafetyContactsBlock';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { SettingsColumns } from '@/components/ui/SettingsColumns';
import { useSearchTitle } from '@/lib/useSearchTitle';

import { useLegalVersions } from '../hooks/useLegalVersions';
import { chooseLegalVersion } from '../lib/chooseLegalVersion';
import { isLegalDocumentSlug, type LegalDocumentSlug } from '../lib/legalDocumentList';

import { LegalDocumentNav } from './LegalDocumentNav';
import { LegalDocumentView } from './LegalDocumentView';

/**
 * Loads one document and shows it, or says plainly why it can't.
 *
 * @returns grey placeholder lines while it loads, an error with "Try again", or the document
 */
function LegalDocumentLoader({ documentSlug }: { documentSlug: LegalDocumentSlug }) {
  const { t, i18n } = useTranslation('legal');
  const versions = useLegalVersions(documentSlug);

  // Step 1: still loading.
  if (versions.isPending) return <PagePlaceholder shape="text" isInsidePage />;
  // Step 2: the database couldn't be reached; say so and offer to try again.
  if (versions.isError) {
    return (
      <div className="flex flex-col items-start gap-3">
        <Notice tone="error" title={t('loadFailed.title')}>
          {t('loadFailed.body')}
        </Notice>
        <Button variant="secondary" onClick={() => void versions.refetch()}>
          {t('loadFailed.retry')}
        </Button>
      </div>
    );
  }
  // Step 3: pick the version and language, then show it.
  const chosen = chooseLegalVersion(versions.data, i18n.language);
  if (chosen.current === null) {
    return <EmptyState title={t('notFound.title')} description={t('notFound.body')} />;
  }
  return (
    <LegalDocumentView
      documentSlug={documentSlug}
      chosen={{ ...chosen, current: chosen.current }}
    />
  );
}

/**
 * The side column: the heading, its meta line and the documents, as on board J08.
 *
 * @returns the side column's contents
 */
function LegalSide() {
  const { t } = useTranslation('legal');
  return (
    <>
      <div className="flex flex-col gap-2">
        <h1 className="m-0 type-title break-words text-ink-heading lg:type-display">
          {t('sideHeading')}
        </h1>
        <p className="m-0 type-meta text-ink-muted">{t('sideMeta')}</p>
      </div>
      <LegalDocumentNav />
    </>
  );
}

/**
 * Renders the Legal centre for the document in the address.
 *
 * @returns the page
 */
export function LegalCentrePage() {
  const { t } = useTranslation('legal');
  const { documentSlug } = useParams();
  const knownSlug = isLegalDocumentSlug(documentSlug) ? documentSlug : null;
  const documentTitle = knownSlug === null ? t('centreName') : t(`documents.${knownSlug}.name`);
  // SEO-FIX-5: "Termeni și condiții · Reguli, drepturi și date · SiteName", 50 to 60 characters.
  const searchTitle = useSearchTitle(documentTitle, 'legal');

  return (
    <PageContainer className="tmc-rise pt-10 pb-12">
      <title>{searchTitle}</title>
      <SettingsColumns side={<LegalSide />}>
        {knownSlug === null ? (
          <EmptyState title={t('notFound.title')} description={t('notFound.body')} />
        ) : (
          <LegalDocumentLoader key={knownSlug} documentSlug={knownSlug} />
        )}
        {/* The Contact document carries the helplines for the visitor's country (S1-E10-13a, Q9d);
            Contact us and the report form close every document (LegalQuestions). */}
        {knownSlug === 'contact' && <SafetyContactsBlock />}
      </SettingsColumns>
    </PageContainer>
  );
}

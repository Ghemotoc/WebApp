/**
 * LegalCentrePage: the Legal centre, screen 7.2 (story S1-E14-01).
 *
 * Who shows it: the router (src/app/router.tsx) for /legal/:documentSlug; /legal goes to the terms.
 * The footer, the sign-up form (S1-E2-01) and Settings (S1-E2-04) link here.
 * What it shows: since NEWLOOK-12b the settings layout of board J08 (SettingsColumns): a side
 * column with the name "Legal", its meta line and the list of documents, and beside it the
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
 * The main heading and the browser tab of a legal page that has no document to show: an address
 * with no document, or a text that couldn't load. A document names its page itself
 * (LegalDocumentView; S1-E14-19).
 *
 * @param props.name - the words for both
 * @returns the title and the heading
 */
function LegalStandInHeading({ name }: { name: string }) {
  const searchTitle = useSearchTitle(name, 'legal');
  return (
    <>
      <title>{searchTitle}</title>
      <h1 className="m-0 type-title break-words text-ink-heading lg:type-display">{name}</h1>
    </>
  );
}

/**
 * What an address with no legal document shows.
 *
 * @returns the area's name as the main heading, and a box that points at the list of documents
 */
function LegalNotFound() {
  const { t } = useTranslation('legal');
  return (
    <>
      <LegalStandInHeading name={t('centreName')} />
      <EmptyState title={t('notFound.title')} description={t('notFound.body')} />
    </>
  );
}

/**
 * Loads one document and shows it, or says plainly why it can't. While it loads, the page sets no
 * title of its own, so the one the server wrote stays and never changes under the reader
 * (S1-E14-19).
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
        <LegalStandInHeading name={t(`documents.${documentSlug}.name`)} />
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
    return <LegalNotFound />;
  }
  return (
    <LegalDocumentView
      documentSlug={documentSlug}
      chosen={{ ...chosen, current: chosen.current }}
    />
  );
}

/**
 * The side column: the name of the area, its meta line and the documents, as on board J08.
 *
 * @returns the side column's contents
 */
function LegalSide() {
  const { t } = useTranslation('legal');
  return (
    <>
      <div className="flex flex-col gap-2">
        {/* Words, not a heading: the document's own name is the main heading (S1-E14-19). */}
        <p className="m-0 font-heading type-heading break-words text-ink-heading">
          {t('sideHeading')}
        </p>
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
  const { documentSlug } = useParams();
  const knownSlug = isLegalDocumentSlug(documentSlug) ? documentSlug : null;

  return (
    <PageContainer className="tmc-rise pt-10 pb-12">
      <SettingsColumns side={<LegalSide />}>
        {knownSlug === null ? (
          <LegalNotFound />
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

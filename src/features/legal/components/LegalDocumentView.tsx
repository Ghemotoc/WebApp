/**
 * LegalDocumentView: one legal document, as on board 7.2 (story S1-E14-01).
 *
 * Who uses it: LegalCentrePage, once the versions have loaded.
 * What it shows: the main column of board J08 (NEWLOOK-12b; the side column with the list of
 * documents is LegalCentrePage's). The document's title as the page's main heading and in the
 * browser tab (S1-E14-19; the board leaves it out, docs/board-fixes.md); the board's one-line introduction; the status note (version,
 * date, languages) with its document icon; a note when the text is shown in English because the
 * reader's language has none yet (drafting notes stay off the page, AUDIT-1); the document's own
 * "In short" as a box; then each part as a box (kit `.setcard.lgpart`), its short version first and
 * the full text folded under it; then "Questions or a report?" as one more box, which the board
 * leaves out (docs/board-fixes.md).
 * No "Draft" label, lawyer note or version history shows to readers (Robert, 9 Dec 2026, LEGAL-3a:
 * nothing public says "draft"; earlier versions stay in the database and the acceptance records).
 * What it calls: fillBrandTokens (brand values from src/config/brand.ts) and parseLegalDocument.
 */
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';
import { brand } from '@/config/brand';
import { useSearchTitle } from '@/lib/useSearchTitle';

import type { ChosenLegalVersion } from '../lib/chooseLegalVersion';
import { fillBrandTokens } from '../lib/fillBrandTokens';
import { formatLegalDate, type LegalDocumentSlug } from '../lib/legalDocumentList';
import { parseLegalDocument } from '../lib/parseLegalDocument';

import { LegalMarkdown } from './LegalMarkdown';
import { LegalSectionCard } from './LegalSectionCard';
import { CountryLegalSections } from './CountryLegalSections';
import { LegalQuestions } from './LegalQuestions';
import { languageAttributes } from '@/lib/text-direction';
import { useOpenInterfaceLanguages } from '@/features/language/hooks/useOpenInterfaceLanguages';
import { languageNamesIn } from '@/lib/language-names';

/** What the view needs. */
interface LegalDocumentViewProps {
  documentSlug: LegalDocumentSlug;
  /** The version to show, from chooseLegalVersion; current is never null here. */
  chosen: ChosenLegalVersion & { current: NonNullable<ChosenLegalVersion['current']> };
}

/**
 * The status line under the title: version, date and languages (a meta line since CALM-9d).
 * It carries no draft or checked state (Robert, 9 Dec 2026, LEGAL-3a).
 *
 * @returns a labelled meta line
 */
function LegalStatusPills({ chosen }: Pick<LegalDocumentViewProps, 'chosen'>) {
  const { t, i18n } = useTranslation('legal');
  const { current, history } = chosen;
  // Only the languages that are open: a text that waits for its language to open isn't named
  // (S1-E18-01). One language alone says nothing worth a line.
  const openLanguages = useOpenInterfaceLanguages();
  const languages = openLanguages.filter((code) => history[0]?.languages.includes(code));
  // CALM-9d: one meta line of facts, the version first.
  return (
    <MetaLine
      label={t('status.label')}
      facts={[
        { text: t('status.version', { version: current.version_label }) },
        {
          text: t('status.updated', { date: formatLegalDate(current.published_at, i18n.language) }),
        },
        {
          text:
            languages.length > 1
              ? t('status.inLanguages', { languages: languageNamesIn(languages, i18n.language) })
              : '',
        },
      ]}
    />
  );
}

/** The look of every box on the page (kit `.setcard`): Isabelline, 16 px corners. */
export const legalBoxClassName = 'flex min-w-0 flex-col gap-3 rounded-card bg-surface px-6 py-6';

/**
 * The document's name as the page's main heading and in the browser tab, the same words the server
 * writes into the first HTML (server/legal-head.ts; S1-E14-19), the board's one-line introduction
 * and the status note. Only the legal text carries its own language
 * (lang); the interface text around it is in the interface language (WCAG 2.2, 3.1.2).
 *
 * @returns the header
 */
function LegalDocumentHeader({ chosen }: Pick<LegalDocumentViewProps, 'chosen'>) {
  const { t } = useTranslation('legal');
  // The document's own name, for the main heading and the browser tab (S1-E14-19).
  const title = fillBrandTokens(chosen.current.title, brand);
  // SEO-FIX-5: "Terms of use · Rules, rights and privacy · SiteName", as the server writes it.
  const searchTitle = useSearchTitle(title, 'legal');
  return (
    <>
      <title>{searchTitle}</title>
      <h1
        id="legal-document-title"
        {...languageAttributes(chosen.current.language)}
        className="m-0 type-title break-words text-ink-heading lg:type-display"
      >
        {title}
      </h1>
      <p className="m-0 type-body">{t('lead')}</p>
      {/* The status note (kit .notice): the document icon, then the facts. */}
      <div className="flex items-start gap-3 rounded-card bg-surface px-5 py-4">
        {/* The icon sits in a box as tall as one line of text, so it lines up with the first line. */}
        <span className="flex h-6 shrink-0 items-center text-ink-heading">
          <ActionIcon name="document" size={20} />
        </span>
        <LegalStatusPills chosen={chosen} />
      </div>
    </>
  );
}

/**
 * Renders the document.
 *
 * @returns the document's section of the page
 */
export function LegalDocumentView({ documentSlug, chosen }: LegalDocumentViewProps) {
  const { t } = useTranslation('legal');
  const { current } = chosen;
  // Step 1: fill the brand values, then cut the text into its parts.
  const body = fillBrandTokens(current.body_markdown, brand);
  const parsed = parseLegalDocument(body);

  return (
    <section aria-labelledby="legal-document-title" className="flex min-w-0 flex-col gap-5">
      <LegalDocumentHeader chosen={chosen} />
      {/* Step 2: a note when the text is in English because the reader's language has none yet. */}
      {chosen.isFallbackLanguage && <Notice tone="info">{t('fallbackLanguage')}</Notice>}
      {/* Step 3: the document's own summary, in the white inner box every part's short version uses. */}
      <section aria-labelledby="legal-summary-heading" className={legalBoxClassName}>
        <h2 id="legal-summary-heading" className="m-0 type-heading text-ink-heading">
          {t('summaryHeading')}
        </h2>
        <div className="rounded-field bg-surface-inner px-5 py-4">
          <LegalMarkdown markdown={parsed.summaryMarkdown} language={current.language} />
        </div>
      </section>
      {/* Step 4: each part as a box. */}
      {parsed.sections.map((section) => (
        <LegalSectionCard
          key={`${section.number ?? 'note'}-${section.title}`}
          section={section}
          textLanguage={current.language}
        />
      ))}
      {/* "Your country" and "Ages by country", under the privacy notice and the terms (MARKETS-1). */}
      {(documentSlug === 'privacy' || documentSlug === 'terms') && <CountryLegalSections />}
      {/* Step 5: the questions, the old side column, as one more box. */}
      <div className={legalBoxClassName}>
        <LegalQuestions />
      </div>
    </section>
  );
}

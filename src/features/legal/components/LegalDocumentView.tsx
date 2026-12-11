/**
 * LegalDocumentView: one legal document, as on board 7.2 (story S1-E14-01).
 *
 * Who uses it: LegalCentrePage, once the versions have loaded.
 * What it shows: the main column of board J08 (NEWLOOK-12b; the side column with the list of
 * documents is LegalCentrePage's). The document's title for screen readers (the list's current
 * link shows it on screen, as drawn); the board's one-line introduction; the status note (draft,
 * version, date, languages) with its document icon; notes when the text is a draft translation or
 * is shown in English because the reader's language has none yet (drafting notes stay off the
 * page, AUDIT-1); the document's own "In short" as a box; then each part as a box (kit
 * `.setcard.lgpart`), its short version first and the full text folded under it; then the version
 * history and "Questions or a report?" as two more boxes, which the board leaves out
 * (docs/board-fixes.md).
 * What it calls: fillBrandTokens (brand values from src/config/brand.ts) and parseLegalDocument.
 */
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';
import { brand } from '@/config/brand';

import type { ChosenLegalVersion } from '../lib/chooseLegalVersion';
import { fillBrandTokens } from '../lib/fillBrandTokens';
import { formatLegalDate, type LegalDocumentSlug } from '../lib/legalDocumentList';
import { parseLegalDocument } from '../lib/parseLegalDocument';

import { LegalMarkdown } from './LegalMarkdown';
import { LegalSectionCard } from './LegalSectionCard';
import { CountryLegalSections } from './CountryLegalSections';
import { LegalQuestions } from './LegalQuestions';
import { LegalVersionHistory } from './LegalVersionHistory';
import { languageAttributes } from '@/lib/text-direction';

/** What the view needs. */
interface LegalDocumentViewProps {
  documentSlug: LegalDocumentSlug;
  /** The version to show, from chooseLegalVersion; current is never null here. */
  chosen: ChosenLegalVersion & { current: NonNullable<ChosenLegalVersion['current']> };
}

/**
 * The status line under the title: draft or checked, version, date and languages (a meta line
 * since CALM-9d).
 *
 * @returns a labelled meta line
 */
function LegalStatusPills({ chosen }: Pick<LegalDocumentViewProps, 'chosen'>) {
  const { t, i18n } = useTranslation('legal');
  const { current, history } = chosen;
  const hasBothLanguages = ['ro', 'en'].every((language) =>
    history[0]?.languages.includes(language),
  );
  // CALM-9d: one meta line, the draft or checked state first in bold, then the facts.
  return (
    <MetaLine
      label={t('status.label')}
      facts={[
        {
          text: current.is_lawyer_reviewed ? t('status.reviewed') : t('status.draft'),
          kind: 'state',
        },
        { text: t('status.version', { version: current.version_label }) },
        {
          text: t('status.updated', { date: formatLegalDate(current.published_at, i18n.language) }),
        },
        { text: hasBothLanguages ? t('status.bothLanguages') : '' },
      ]}
    />
  );
}

/** The look of every box on the page (kit `.setcard`): Isabelline, 16 px corners. */
export const legalBoxClassName = 'flex min-w-0 flex-col gap-3 rounded-card bg-surface px-6 py-6';

/**
 * The title (for screen readers: the list's current link shows it on screen, as on board J08), the
 * board's one-line introduction and the status note. Only the legal text carries its own language
 * (lang); the interface text around it is in the interface language (WCAG 2.2, 3.1.2).
 *
 * @returns the header
 */
function LegalDocumentHeader({ chosen }: Pick<LegalDocumentViewProps, 'chosen'>) {
  const { t } = useTranslation('legal');
  return (
    <>
      <h2
        id="legal-document-title"
        {...languageAttributes(chosen.current.language)}
        className="sr-only"
      >
        {fillBrandTokens(chosen.current.title, brand)}
      </h2>
      <p className="m-0 type-body">{t('lead')}</p>
      {/* The status note (kit .notice): the document icon, then the draft state and the facts. */}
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
  const isDraftTranslation = current.language === 'ro' && !current.is_lawyer_reviewed;

  return (
    <section aria-labelledby="legal-document-title" className="flex min-w-0 flex-col gap-5">
      <LegalDocumentHeader chosen={chosen} />
      {/* Step 2: notes about the text itself. */}
      {isDraftTranslation && <Notice tone="warning">{t('translationDraft')}</Notice>}
      {chosen.isFallbackLanguage && <Notice tone="info">{t('fallbackLanguage')}</Notice>}
      {/* Step 3: the document's own summary, in the white inner box every part's short version uses. */}
      <section aria-labelledby="legal-summary-heading" className={legalBoxClassName}>
        <h3 id="legal-summary-heading" className="m-0 type-heading text-ink-heading">
          {t('summaryHeading')}
        </h3>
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
      {/* Step 5: the version history and the questions, the old side column, as two boxes. */}
      <div className={legalBoxClassName}>
        <LegalVersionHistory history={chosen.history} />
      </div>
      <div className={legalBoxClassName}>
        <LegalQuestions />
      </div>
    </section>
  );
}

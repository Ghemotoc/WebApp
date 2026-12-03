/**
 * RecordPage: the one layout of a staff record page (story S1-E11-48, STAFF-6; staff redesign
 * approved by Robert, 27 Nov 2026): an account, case, story, data request, ticket, mail thread,
 * contest or campaign.
 *
 * Top: the back link, the title and a meta line with the record's state. Left: the folding
 * sections, with Open all and Close all above them. Right: a sticky "What you can do" box with
 * the record's main actions, so they stay in reach while the sections scroll. Which sections are
 * open is remembered per person and per kind of record (useRecordSections). Staff screens are
 * drawn at desktop width (Robert, 22 Nov 2026); under 1280 px the box sits above the sections at
 * full width, so nothing scrolls sideways (CLAUDE.md rule 21).
 * Who shows it: CasePage and AccountPage today; the other record pages move onto it in S1-E11-55.
 * What it calls: useRecordSections, FoldingSection, MetaLine.
 */
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ButtonRow } from '@/components/ui/ButtonRow';
import { Button } from '@/components/ui/Button';
import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';

import type { RecordPageKind } from '../../api/staffPreferences';
import { useRecordSections } from '../../hooks/useRecordSections';

import { FoldingSection } from './FoldingSection';

/** One folding section of a record page. */
export interface RecordSection {
  /** Its name in the database: lower case, digits and underscores ("account_history"). */
  id: string;
  /** The words on its heading. */
  title: string;
  /** The one line shown while it is closed. */
  summary?: string;
  /** Whether it starts open for a person who never folded it. */
  isOpenByDefault: boolean;
  /** What it holds. */
  content: ReactNode;
}

/** What the page needs. */
export interface RecordPageProps {
  /** The kind of record, which keys the remembered sections. */
  kind: RecordPageKind;
  /** The back link: where it goes and its words. */
  back: { href: string; label: string };
  /** The record's title, the page's h1. */
  title: string;
  /** The state and other facts under the title; the state first. */
  facts: readonly MetaFact[];
  /** Anything else under the title (signals, a pen name). */
  intro?: ReactNode;
  /** The folding sections, top to bottom. Sections with no content are left out by the caller. */
  sections: RecordSection[];
  /** The main actions, in the "What you can do" box. Nothing draws no box. */
  actions?: ReactNode;
}

/**
 * The folding sections with Open all and Close all above them.
 *
 * @returns the left column
 */
function RecordSections({ kind, sections }: Pick<RecordPageProps, 'kind' | 'sections'>) {
  const { t } = useTranslation('staff');
  const state = useRecordSections(
    kind,
    sections.map((section) => ({ id: section.id, isOpenByDefault: section.isOpenByDefault })),
  );
  return (
    <div className="flex min-w-0 flex-1 flex-col gap-6">
      {/* Step 1: open or close every section at once. */}
      <ButtonRow>
        <Button variant="text" onClick={state.openAll}>
          {t('record.openAll')}
        </Button>
        <Button variant="text" onClick={state.closeAll}>
          {t('record.closeAll')}
        </Button>
      </ButtonRow>
      {state.saveFailed && <Notice tone="error">{t('record.saveFailed')}</Notice>}
      {/* Step 2: each section, open or closed as the person left it. */}
      {sections.map((section) => (
        <FoldingSection
          key={section.id}
          title={section.title}
          summary={section.summary}
          isOpen={state.isOpen(section.id)}
          onToggle={() => state.setOpen({ [section.id]: !state.isOpen(section.id) })}
        >
          {section.content}
        </FoldingSection>
      ))}
    </div>
  );
}

/**
 * The sticky box of main actions on the right.
 *
 * @returns the box
 */
function ActionsBox({ children }: { children: ReactNode }) {
  const { t } = useTranslation('staff');
  return (
    <aside
      aria-labelledby="record-actions-heading"
      className="order-first flex w-full min-w-0 flex-col gap-4 rounded-card border border-border bg-surface p-6 xl:sticky xl:top-24 xl:order-none xl:max-h-[calc(100dvh-8rem)] xl:w-[400px] xl:shrink-0 xl:overflow-y-auto"
    >
      <h2 id="record-actions-heading" className="m-0 type-subheading text-ink-heading">
        {t('record.whatYouCanDo')}
      </h2>
      {children}
    </aside>
  );
}

/**
 * Renders the page's body: heading, sections and actions.
 *
 * @returns the record page
 */
export function RecordPage({
  kind,
  back,
  title,
  facts,
  intro,
  sections,
  actions,
}: RecordPageProps) {
  return (
    <div className="flex flex-col gap-6">
      {/* Step 1: back, title and state. */}
      <div className="flex max-w-[720px] flex-col gap-2">
        <Link to={back.href} className="w-fit type-body font-semibold text-link underline">
          {back.label}
        </Link>
        <h1 className="m-0 type-title break-words text-ink-heading">{title}</h1>
        <MetaLine facts={facts} />
        {intro}
      </div>
      {/* Step 2: sections on the left, the actions box on the right. */}
      <div className="flex flex-col gap-8 xl:flex-row xl:items-start">
        <RecordSections kind={kind} sections={sections} />
        {actions !== undefined && actions !== null && <ActionsBox>{actions}</ActionsBox>}
      </div>
    </div>
  );
}

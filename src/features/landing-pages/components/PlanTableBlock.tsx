/**
 * PlanTableBlock: "Plans side by side", the Plans page's table with one row per feature and one
 * column per plan (bundle PLANS-1, board A10b of the website new look, canvas V64, V67 and V68).
 *
 * Board rules: rows in groups (Reading, Writing, Readers and stats), each row a feature's bold
 * name over its benefit line; a tick, a grey cross (never red) or a value in words in each cell;
 * the last plan's column is lilac with a plum edge; the Story Atlas row has an "i" tip; no prices,
 * no Buy buttons and no earnings row (Robert, 12 Dec 2026). The words come from the CMS block
 * (CLAUDE.md rule 4).
 * Accessibility: a real table with column, row and row group headers; a tick or cross is drawn
 * as an icon with its words for screen readers ("Included", "Not included"). On a phone the table
 * keeps its width and scrolls sideways inside a labelled, focusable region (kit .pltablewrap), with
 * the feature names staying at the left edge.
 * Who shows it: LandingBlockView, for a block of kind plan_table.
 * What it calls: parsePlanColumns and parsePlanRows (lib/planBlocks.ts), InfoTooltip for a tip.
 */
import { useId } from 'react';

import { CheckIcon } from '@/components/icons/CheckIcon';
import { CrossIcon } from '@/components/icons/CrossIcon';
import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { cn } from '@/lib/utils';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';
import {
  parsePlanColumns,
  parsePlanRows,
  type PlanCell,
  type PlanColumn,
  type PlanFeature,
} from '../lib/planBlocks';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

/** What the block needs: the block and the language the visitor reads. */
interface PlanTableBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/** Every cell: the kit's 16 px by 24 px padding (12 px on phones) and the line under it. */
const cellClassName = 'border-b border-border px-3 py-4 align-middle sm:px-6';

/** The last plan's cells: lilac with a plum edge on both sides (board A10b: Premium). */
const highlightClassName = 'border-x-2 border-x-chip-on bg-hero';

/**
 * One cell's look: a tick, a grey cross or the words.
 *
 * @returns the cell's content
 */
function PlanCellView({ cell }: { cell: PlanCell }) {
  const { t } = useLandingPageTranslation();
  if (cell.kind === 'words') return <span className="type-body text-ink">{cell.words}</span>;
  // The icon is decoration; the words beside it are what a screen reader says.
  const isYes = cell.kind === 'yes';
  return (
    <span className={cn('inline-flex', isYes ? 'text-chip-on' : 'text-ink-muted')}>
      {isYes ? <CheckIcon size={18} /> : <CrossIcon size={16} />}
      <span className="sr-only">{t(isYes ? 'plans.included' : 'plans.notIncluded')}</span>
    </span>
  );
}

/**
 * One feature row: its header cell (name, benefit line and any tip), then one cell per plan.
 *
 * @returns the row
 */
function PlanFeatureRow({ feature }: { feature: PlanFeature }) {
  const { t } = useLandingPageTranslation();
  const tipId = useId();
  const lastCell = feature.cells.length - 1;
  return (
    <tr>
      {/* The feature stays at the left edge while a phone scrolls the table sideways. */}
      <th scope="row" className={cn(cellClassName, 'sticky left-0 bg-paper text-left')}>
        <span className="flex items-center type-label font-semibold text-ink-heading">
          <span className="min-w-0">{feature.name}</span>
          {feature.tip !== '' && (
            <InfoTooltip
              tooltipId={tipId}
              buttonLabel={t('plans.tipLabel', { feature: feature.name })}
              text={feature.tip}
              isFact
            />
          )}
        </span>
        <span className="mt-1 block type-meta font-normal text-ink-muted">{feature.benefit}</span>
      </th>
      {feature.cells.map((cell, position) => (
        <td
          key={String(position)}
          className={cn(cellClassName, 'text-center', position === lastCell && highlightClassName)}
        >
          <PlanCellView cell={cell} />
        </td>
      ))}
    </tr>
  );
}

/**
 * The header row: an unseen "Feature" over the names, then each plan's name and state.
 *
 * @returns the table head
 */
function PlanTableHead({ columns }: { columns: PlanColumn[] }) {
  const { t } = useLandingPageTranslation();
  const lastColumn = columns.length - 1;
  return (
    <thead>
      <tr>
        <th scope="col" className={cn(cellClassName, 'box-surface sticky left-0')}>
          <span className="sr-only">{t('plans.featureColumn')}</span>
        </th>
        {columns.map((column, position) => (
          <th
            key={`${String(position)}-${column.name}`}
            scope="col"
            className={cn(
              cellClassName,
              'text-center',
              position === lastColumn ? highlightClassName : 'box-surface',
            )}
          >
            <span className="block type-subheading text-ink-heading">{column.name}</span>
            <span className="mt-1 block type-meta font-normal text-ink-muted">{column.state}</span>
          </th>
        ))}
      </tr>
    </thead>
  );
}

/**
 * Renders the heading, the table and the line under it.
 *
 * @returns the section
 */
export function PlanTableBlock({ block, language }: PlanTableBlockProps) {
  const headingId = useId();
  // Step 1: the plans first, because each row needs one value per plan.
  const columns = parsePlanColumns(wordsOf(block, language, 'columns'));
  const groups = parsePlanRows(wordsOf(block, language, 'rows'), columns.length);
  const note = wordsOf(block, language, 'note');
  return (
    <section className="flex flex-col gap-6">
      <h2 id={headingId} className="m-0 type-h2 text-ink-heading">
        {wordsOf(block, language, 'heading')}
      </h2>
      {/* Step 2: the table, in a region a keyboard can scroll on a phone (kit .pltablewrap).
          "relative" makes the region the box its sr-only words are placed in, so those
          absolutely placed words scroll inside it instead of widening the page at 390 px. */}
      <div
        role="region"
        aria-labelledby={headingId}
        tabIndex={0}
        className="relative overflow-x-auto rounded-card border border-border"
      >
        <table className="w-full min-w-[640px] table-fixed border-separate border-spacing-0">
          <colgroup>
            <col className="w-[34%]" />
            {columns.map((column, position) => (
              <col key={`${String(position)}-${column.name}`} />
            ))}
          </colgroup>
          <PlanTableHead columns={columns} />
          {groups.map((group, groupPosition) => (
            <tbody key={`${String(groupPosition)}-${group.name}`}>
              {group.name !== '' && (
                <tr>
                  <th
                    scope="rowgroup"
                    colSpan={columns.length + 1}
                    className="box-surface border-b border-border px-6 py-3 text-left type-card-title text-ink-heading"
                  >
                    {group.name}
                  </th>
                </tr>
              )}
              {group.features.map((feature, position) => (
                <PlanFeatureRow key={`${String(position)}-${feature.name}`} feature={feature} />
              ))}
            </tbody>
          ))}
        </table>
      </div>
      {note !== '' && <p className="m-0 type-meta text-ink-muted">{note}</p>}
    </section>
  );
}

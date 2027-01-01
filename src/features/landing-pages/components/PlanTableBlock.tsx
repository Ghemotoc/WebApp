/**
 * PlanTableBlock: "Compare the plans", the Plans page's table with one row per feature and one
 * column per plan (bundle PLANS-1; redrawn in S1-E20-14, Anna's drawing, approved by Robert,
 * 31 Dec 2026).
 *
 * Drawing rules: rows in groups (Reading, Writing, Readers and stats), each row a feature's bold
 * name over its benefit line; a tick, a grey cross (never red) or a value in words in each cell;
 * the last plan's column is lilac with no outline; no prices, no Buy buttons and no earnings row
 * (Robert, 12 Dec 2026). The words come from the CMS block (CLAUDE.md rule 4).
 * On phones (under 768 px) nothing scrolls sideways: each feature's name takes a line of its own and
 * the plans' values stand side by side under it, each under its plan's name.
 * Accessibility: a real table with column, row and row group headers. Browsers forget that a table
 * is a table when CSS lays its rows out as a grid, so every part also names its role. The plan name
 * over a value on phones is hidden from screen readers, which read it from the column header. A
 * tick or cross is drawn as an icon with its words ("Included", "Not included").
 * Who shows it: LandingBlockView, for a block of kind plan_table.
 * What it calls: parsePlanColumns and parsePlanRows (lib/planBlocks.ts), InfoTooltip for a tip.
 */
/* eslint-disable jsx-a11y/no-redundant-roles, jsx-a11y/no-interactive-element-to-noninteractive-role --
   the roles look redundant, but the phone layout needs them (see Accessibility above). */
import { useId, type CSSProperties } from 'react';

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
  type PlanGroup,
} from '../lib/planBlocks';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

/** What the block needs: the block and the language the visitor reads. */
interface PlanTableBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/** Every cell's padding from 768 px. */
const cellClassName = 'md:px-5 md:py-4 md:align-middle';

/** One value: centred, and on phones in small type under its plan's name. */
const valueClassName = 'min-w-0 px-2 pt-2 pb-4 text-center md:border-t md:border-border';

/** The last plan's column: lilac by day, grey at night. */
const highlightClassName = 'bg-card-lilac';

/** A row on phones: the feature's name across, then one column per plan. */
const rowClassName = 'max-md:grid max-md:grid-cols-[repeat(var(--plan-count),minmax(0,1fr))]';

/**
 * One cell's look: a tick, a grey cross or the words.
 *
 * @returns the cell's content
 */
function PlanCellView({ cell }: { cell: PlanCell }) {
  const { t } = useLandingPageTranslation();
  if (cell.kind === 'words') {
    return (
      <span className="type-meta wrap-break-word hyphens-auto text-ink-heading md:type-body">
        {cell.words}
      </span>
    );
  }
  // The icon is decoration; the words beside it are what a screen reader says.
  const isYes = cell.kind === 'yes';
  return (
    <span className={cn('inline-flex', isYes ? 'text-ink-heading' : 'text-ink-muted')}>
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
function PlanFeatureRow({ feature, columns }: { feature: PlanFeature; columns: PlanColumn[] }) {
  const { t } = useLandingPageTranslation();
  const tipId = useId();
  const lastCell = feature.cells.length - 1;
  return (
    <tr role="row" className={rowClassName}>
      <th
        scope="row"
        role="rowheader"
        className={cn(
          cellClassName,
          'border-t border-border px-4 pt-4 pb-2 text-left max-md:col-span-full',
        )}
      >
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
          role="cell"
          className={cn(cellClassName, valueClassName, position === lastCell && highlightClassName)}
        >
          <span
            aria-hidden="true"
            className="mb-1 block type-meta font-semibold text-ink-muted md:hidden"
          >
            {columns[position]?.name}
          </span>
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
    // Phones don't see the head, because each value has its plan's name; screen readers still do.
    <thead role="rowgroup" className="max-md:sr-only">
      <tr role="row">
        <th scope="col" role="columnheader" className={cn(cellClassName, 'bg-surface')}>
          <span className="sr-only">{t('plans.featureColumn')}</span>
        </th>
        {columns.map((column, position) => (
          <th
            key={`${String(position)}-${column.name}`}
            scope="col"
            role="columnheader"
            className={cn(
              cellClassName,
              'text-center',
              position === lastColumn ? highlightClassName : 'bg-surface',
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
 * One group of rows: its name across the table, with the last plan's color running through on wide
 * screens, then its features.
 *
 * @returns the table body
 */
function PlanGroupRows({ group, columns }: { group: PlanGroup; columns: PlanColumn[] }) {
  return (
    <tbody role="rowgroup" className="max-md:block">
      {group.name !== '' && (
        <tr role="row" className="max-md:block">
          <th
            scope="rowgroup"
            role="rowheader"
            colSpan={columns.length}
            className="bg-surface border-t border-border px-4 py-3 text-left type-card-title text-ink-heading max-md:block md:px-5"
          >
            {group.name}
          </th>
          <td
            aria-hidden="true"
            className={cn('border-t border-border max-md:hidden', highlightClassName)}
          />
        </tr>
      )}
      {group.features.map((feature, position) => (
        <PlanFeatureRow
          key={`${String(position)}-${feature.name}`}
          feature={feature}
          columns={columns}
        />
      ))}
    </tbody>
  );
}

/**
 * Renders the heading, the line that says from when the table holds, the table and the line under
 * it.
 *
 * @returns the section
 */
export function PlanTableBlock({ block, language }: PlanTableBlockProps) {
  const headingId = useId();
  // Step 1: the plans first, because each row needs one value per plan.
  const columns = parsePlanColumns(wordsOf(block, language, 'columns'));
  const groups = parsePlanRows(wordsOf(block, language, 'rows'), columns.length);
  const intro = wordsOf(block, language, 'intro');
  const note = wordsOf(block, language, 'note');
  return (
    <section className="flex flex-col gap-6">
      <h2
        id={headingId}
        className="m-0 mb-2 type-h2 text-ink-heading sm:type-title lg:mb-4 lg:type-display"
      >
        {wordsOf(block, language, 'heading')}
      </h2>
      {intro !== '' && <p className="m-0 max-w-none type-body text-ink">{intro}</p>}
      {/* Step 2: the table in its rounded edge. "relative" makes the edge the box its unseen words
          are placed in, so they never widen the page at 390 px. */}
      <div className="relative overflow-hidden rounded-card border border-border">
        <table
          role="table"
          aria-labelledby={headingId}
          className="w-full table-fixed border-separate border-spacing-0 max-md:block"
          style={{ '--plan-count': columns.length } as CSSProperties}
        >
          <colgroup>
            <col className="w-[37%]" />
            {columns.map((column, position) => (
              <col key={`${String(position)}-${column.name}`} />
            ))}
          </colgroup>
          <PlanTableHead columns={columns} />
          {groups.map((group, position) => (
            <PlanGroupRows
              key={`${String(position)}-${group.name}`}
              group={group}
              columns={columns}
            />
          ))}
        </table>
      </div>
      {note !== '' && <p className="m-0 max-w-none type-meta text-ink-muted">{note}</p>}
    </section>
  );
}

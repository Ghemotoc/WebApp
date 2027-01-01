/**
 * TermBlocks: the Classes page's two signature sections (bundle LANDING-FIX-1b; board A10gp, kit
 * factsTable(); redrawn in S1-E11-96): the first weeks as numbered cards, and the facts a principal
 * asks first as a table of labels and values.
 *
 * Both are lists of entries (a title and a few words, the same editor as Cards and Steps): a
 * Timeline entry's title is "Set up the class", numbered by its place, or "Week 1 · Set up the
 * class" (the part before " · " stands in for the number), a Facts table entry is a label and its value. Every word comes from the CMS.
 * S1-E20-22 (Where to post): a Facts table with a tint takes the shared page drawing of epic S1-E20,
 * a tinted band that folds into rows on phones; without a tint it stays as it was.
 * S1-E20-25: a Facts table can have an icon beside each label.
 * Who shows it: SignatureBlockView. What it calls: wordsOf, entriesOf, tintClassOf, PhoneFold and PlaceIcon.
 */
import { PlaceIcon } from '@/components/icons/PlaceIcon';
import { useIsPhoneWidth } from '@/components/ui/useIsPhoneWidth';
import { parseRowIcons, type PlaceIconName } from '@/lib/place-icons';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';
import { entriesOf } from '../lib/entries';
import { tintClassOf } from '../lib/tints';

import { PhoneFold } from './PhoneFold';

/** Both headings, in the product pages' sizes. */
const headingClass = 'm-0 type-h2 text-ink-heading sm:type-title lg:type-display';

/** What each block needs. */
interface TermBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/**
 * Splits a timeline entry's title at its first " · " into the week tag and the step's name.
 *
 * @param title - "Week 1 · Set up the space"
 * @returns the tag ("Week 1") and the name; no tag when the title has no " · "
 */
function weekParts(title: string): { tag: string; name: string } {
  const at = title.indexOf(' · ');
  if (at === -1) return { tag: '', name: title };
  return { tag: title.slice(0, at), name: title.slice(at + 3) };
}

/** The steps' tints in order; they start again after the fourth. */
const stepTints = ['sky', 'yellow', 'pink', 'green'] as const;

/**
 * The steps in order, four across from 1024 px: a tinted card each, with its number, or the short
 * tag staff gave it (S1-E11-96, the drawing of 23 Dec 2026; one line with week tags before).
 *
 * @returns the section
 */
export function TimelineBlock({ block, language }: TermBlockProps) {
  return (
    <section className="flex flex-col gap-8 sm:gap-10">
      <h2 className={headingClass}>{wordsOf(block, language, 'heading')}</h2>
      <ol className="m-0 grid list-none gap-4 p-0 sm:grid-cols-2 lg:grid-cols-[repeat(auto-fit,minmax(200px,1fr))]">
        {entriesOf(block, language).map((entry, position) => {
          const parts = weekParts(entry.title);
          return (
            <li
              key={`${String(position)}-${entry.title}`}
              className={`flex min-w-0 flex-col gap-2 rounded-card p-6 ${tintClassOf(stepTints[position % stepTints.length])}`}
            >
              <span className="pb-2 font-heading type-title text-ink-heading">
                {parts.tag === '' ? position + 1 : parts.tag}
              </span>
              <h3 className="m-0 type-card-title wrap-anywhere text-ink-heading">{parts.name}</h3>
              <p className="m-0 type-body wrap-anywhere text-on-card">{entry.body}</p>
            </li>
          );
        })}
      </ol>
    </section>
  );
}

/**
 * A row's label with its icon, when it has one (S1-E20-25).
 *
 * @returns the label, one line of icon and words
 */
function FactLabel({ title, icon }: { title: string; icon: PlaceIconName | undefined }) {
  if (icon === undefined) return title;
  return (
    <span className="flex items-center gap-3">
      <PlaceIcon name={icon} />
      <span className="min-w-0">{title}</span>
    </span>
  );
}

/**
 * A facts table on a tint (S1-E20-22): labels beside their values from 600 px, and on phones rows
 * that open, the first one open so a reader sees what the others hold.
 *
 * @returns the section
 */
function TintedFactsTable({ block, language }: TermBlockProps) {
  const isPhone = useIsPhoneWidth();
  const entries = entriesOf(block, language);
  const icons = parseRowIcons(block.row_icons);
  return (
    <section className="flex flex-col gap-4 sm:gap-6">
      <h2 className="m-0 type-heading text-ink-heading sm:type-title">
        {wordsOf(block, language, 'heading')}
      </h2>
      {isPhone ? (
        <div className={`rounded-card px-4 ${tintClassOf(block.tint)}`}>
          {entries.map((entry, position) => (
            <PhoneFold
              key={entry.title}
              isOpenAtFirst={position === 0}
              className="border-b border-ink/15 last:border-b-0"
              summary={
                <h3 className="m-0 min-w-0 font-body type-label font-semibold wrap-anywhere text-ink-heading">
                  <FactLabel title={entry.title} icon={icons[position]} />
                </h3>
              }
            >
              <p className="m-0 type-body wrap-anywhere text-ink">{entry.body}</p>
            </PhoneFold>
          ))}
        </div>
      ) : (
        <dl
          className={`m-0 flex flex-col rounded-card px-6 py-4 lg:px-10 ${tintClassOf(block.tint)}`}
        >
          {entries.map((entry, position) => (
            <div
              key={entry.title}
              className="grid grid-cols-[minmax(0,1fr)_minmax(0,3fr)] gap-6 border-b border-ink/15 py-5 last:border-b-0"
            >
              <dt className="type-long font-semibold wrap-anywhere text-ink-heading">
                <FactLabel title={entry.title} icon={icons[position]} />
              </dt>
              <dd className="m-0 max-w-[66ch] type-long wrap-anywhere text-ink">{entry.body}</dd>
            </div>
          ))}
        </dl>
      )}
    </section>
  );
}

/**
 * The facts a principal asks first: labels and values with a fine line between rows
 * (definition of done: label and value rows).
 *
 * @returns the section
 */
export function FactsTableBlock({ block, language }: TermBlockProps) {
  if (block.tint !== undefined) return <TintedFactsTable block={block} language={language} />;
  const icons = parseRowIcons(block.row_icons);
  return (
    <section className="flex flex-col gap-8 sm:gap-10">
      <h2 className={headingClass}>{wordsOf(block, language, 'heading')}</h2>
      <dl className="box-surface m-0 flex flex-col rounded-card border px-6">
        {entriesOf(block, language).map((entry, position) => (
          <div
            key={`${String(position)}-${entry.title}`}
            className="grid gap-1 border-b border-hairline py-4 last:border-b-0 md:grid-cols-[minmax(0,1fr)_minmax(0,2fr)] md:gap-6"
          >
            <dt className="type-label font-semibold text-ink-heading wrap-anywhere">
              <FactLabel title={entry.title} icon={icons[position]} />
            </dt>
            <dd className="m-0 type-body text-ink wrap-anywhere">{entry.body}</dd>
          </div>
        ))}
      </dl>
    </section>
  );
}

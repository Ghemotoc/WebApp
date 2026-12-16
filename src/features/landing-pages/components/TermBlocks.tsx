/**
 * TermBlocks: the Classes page's two signature sections (bundle LANDING-FIX-1b; board A10gp, kit
 * termTimeline() and factsTable()): a term week by week on one line, and the facts a head teacher
 * asks first as a table of labels and values.
 *
 * Both are lists of entries (a title and a few words, the same editor as Cards and Steps): a
 * Timeline entry's title is "Week 1 · Set up the space" (the part before " · " is drawn as the
 * small week tag), a Facts table entry is a label and its value. Every word comes from the CMS.
 * Who shows it: SignatureBlockView. What it calls: wordsOf and entriesOf.
 */
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';
import { entriesOf } from '../lib/entries';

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

/**
 * The term on one line: one card per week, four across from 1024 px, in order.
 *
 * @returns the section
 */
export function TimelineBlock({ block, language }: TermBlockProps) {
  return (
    <section className="flex flex-col gap-8">
      <h2 className="m-0 type-h2 text-ink-heading">{wordsOf(block, language, 'heading')}</h2>
      {/* The weeks have an order, so they are a numbered list; a hairline above each joins them
          into one line from 1024 px, as the board draws the term. */}
      <ol className="m-0 grid list-none gap-6 p-0 sm:grid-cols-2 lg:grid-cols-[repeat(auto-fit,minmax(200px,1fr))]">
        {entriesOf(block, language).map((entry, position) => {
          const parts = weekParts(entry.title);
          return (
            <li
              key={`${String(position)}-${entry.title}`}
              className="flex min-w-0 flex-col gap-2 border-t-2 border-link pt-4"
            >
              {parts.tag !== '' && (
                <span className="type-meta font-semibold text-link">{parts.tag}</span>
              )}
              <h3 className="m-0 type-card-title text-ink-heading wrap-anywhere">{parts.name}</h3>
              <p className="m-0 type-body text-ink-muted wrap-anywhere">{entry.body}</p>
            </li>
          );
        })}
      </ol>
    </section>
  );
}

/**
 * The facts a head teacher asks first: labels and values with a fine line between rows
 * (definition of done: label and value rows).
 *
 * @returns the section
 */
export function FactsTableBlock({ block, language }: TermBlockProps) {
  return (
    <section className="flex flex-col gap-6">
      <h2 className="m-0 type-h2 text-ink-heading">{wordsOf(block, language, 'heading')}</h2>
      <dl className="box-surface m-0 flex flex-col rounded-card border px-6">
        {entriesOf(block, language).map((entry, position) => (
          <div
            key={`${String(position)}-${entry.title}`}
            className="grid gap-1 border-b border-hairline py-4 last:border-b-0 md:grid-cols-[minmax(0,1fr)_minmax(0,2fr)] md:gap-6"
          >
            <dt className="type-label font-semibold text-ink-heading wrap-anywhere">
              {entry.title}
            </dt>
            <dd className="m-0 type-body text-ink wrap-anywhere">{entry.body}</dd>
          </div>
        ))}
      </dl>
    </section>
  );
}

/**
 * NoticeboardBlock: the Together page's signature section (bundle LANDING-FIX-1b; board A10fp,
 * kit noticeboard()): forums and spaces pinned side by side on a noticeboard, then a few facts
 * (comment on the exact line, a person reads every report). It shows where the talking happens
 * before a visitor joins.
 *
 * Every word comes from the CMS (CLAUDE.md rule 4), one pin or fact a line (lib/signatureLines.ts:
 * "Title | the line under it", "Bold start | the rest"); the "Thread" and "Space" tags are
 * interface text. The pins are examples of what the forums hold, drawn as a list, not links: they
 * are not live threads, so nothing on them can be clicked (no invented counts either, Robert,
 * 14 Dec 2026).
 * Who shows it: SignatureBlockView. What it calls: wordsOf, parsePins and parseFacts.
 */
import { ActionIcon, type ActionIconName } from '@/components/icons/ActionIcon';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';
import { parseFacts, parsePins } from '../lib/signatureLines';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

/** What the block needs. */
interface NoticeboardProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/** What one column of pins needs. */
interface PinColumnProps {
  heading: string;
  pins: string;
  /** The small tag at the end of each pin ("Thread", "Space"). */
  tag: string;
}

/** The facts' icons in order (kit: a quote mark, then the report flag). */
const factIcons: readonly ActionIconName[] = ['quote', 'flag', 'shield', 'people'];

/**
 * One column of the board: its heading and its pins, each with a raspberry dot.
 *
 * @returns the column
 */
function PinColumn({ heading, pins, tag }: PinColumnProps) {
  return (
    <div className="flex min-w-0 flex-col gap-4">
      <h3 className="m-0 type-heading text-ink-heading">{heading}</h3>
      <ul className="m-0 flex list-none flex-col gap-3 p-0">
        {parsePins(pins).map((pin, position) => (
          <li
            key={`${String(position)}-${pin.start}`}
            className="flex items-start gap-3 rounded-card border border-hairline bg-surface-inner p-4"
          >
            <span aria-hidden="true" className="mt-2 size-2 shrink-0 rounded-full bg-link" />
            <div className="flex min-w-0 flex-1 flex-col gap-1">
              <p className="m-0 type-card-title text-ink-heading wrap-anywhere">{pin.start}</p>
              {pin.rest !== '' && (
                <p className="m-0 type-meta text-ink-muted wrap-anywhere">{pin.rest}</p>
              )}
            </div>
            <span className="shrink-0 type-meta text-ink-muted">{tag}</span>
          </li>
        ))}
      </ul>
    </div>
  );
}

/**
 * The facts under the board, each with its icon; a bold start when the line has one.
 *
 * @returns the list, or null when there are no facts
 */
function BoardFacts({ facts }: { facts: string }) {
  const lines = parseFacts(facts);
  if (lines.length === 0) return null;
  return (
    <ul className="m-0 grid list-none gap-6 p-0 md:grid-cols-2">
      {lines.map((fact, position) => (
        <li key={`${String(position)}-${fact.rest}`} className="flex items-start gap-3">
          <ActionIcon
            name={factIcons[position % factIcons.length] ?? 'check'}
            size={20}
            className="mt-1 shrink-0 text-ink-heading"
          />
          <p className="m-0 type-body text-ink">
            {fact.start !== '' && <b className="font-semibold text-ink-heading">{fact.start} </b>}
            {fact.rest}
          </p>
        </li>
      ))}
    </ul>
  );
}

/**
 * Renders the block: the heading, the board's two columns in an Isabelline box, then the facts.
 *
 * @returns the section
 */
export function NoticeboardBlock({ block, language }: NoticeboardProps) {
  const { t } = useLandingPageTranslation();
  return (
    <section className="flex flex-col gap-8">
      <h2 className="m-0 type-h2 text-ink-heading">{wordsOf(block, language, 'heading')}</h2>
      <div className="box-surface grid gap-8 rounded-card border p-6 lg:grid-cols-2 lg:p-10">
        <PinColumn
          heading={wordsOf(block, language, 'forums_heading')}
          pins={wordsOf(block, language, 'forums')}
          tag={t('noticeboard.thread')}
        />
        <PinColumn
          heading={wordsOf(block, language, 'spaces_heading')}
          pins={wordsOf(block, language, 'spaces')}
          tag={t('noticeboard.space')}
        />
      </div>
      <BoardFacts facts={wordsOf(block, language, 'facts')} />
    </section>
  );
}

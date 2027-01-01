/**
 * TwoListsBlock: two lists side by side, each in its own box with a link under it (S1-E11-95; the
 * Together page's "Writing forums and spaces", the drawing of 23 Dec 2026). The rows say what a
 * visitor could talk about; they aren't live threads, so only the link can be pressed.
 * S1-E20-25: each list's name can have an icon beside it.
 * Who shows it: ToolBlockView. What it calls: PlaceIcon, parseListRows, parseListLink and useWebsiteLink, so a
 * visitor at /ro stays in Romanian.
 */
import { useId } from 'react';
import { Link } from 'react-router';

import { ArrowRightIcon } from '@/components/icons/ArrowRightIcon';
import { PlaceIcon } from '@/components/icons/PlaceIcon';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { parseRowIcons } from '@/lib/place-icons';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { parseListLink, parseListRows } from '../../lib/talkLines';

/** What the block and each of its lists need. */
interface TwoListsProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/**
 * One list: its name, a line under it, the rows and the link.
 *
 * @param props.side - which of the block's two lists
 * @returns the box
 */
function ListBox({ block, language, side }: TwoListsProps & { side: 'left' | 'right' }) {
  const linkTo = useWebsiteLink();
  const intro = wordsOf(block, language, `${side}_intro`);
  const link = parseListLink(wordsOf(block, language, `${side}_link`));
  const icon = parseRowIcons(block.row_icons)[side === 'left' ? 0 : 1];
  return (
    <div className="flex min-w-0 flex-col gap-1 rounded-card bg-surface p-5 sm:p-8">
      <h3 className="m-0 flex items-center gap-3 type-heading text-ink-heading">
        {icon !== undefined && <PlaceIcon name={icon} />}
        <span className="min-w-0">{wordsOf(block, language, `${side}_title`)}</span>
      </h3>
      {intro !== '' && <p className="m-0 type-body text-ink">{intro}</p>}
      <ul className="m-0 mt-3 list-none divide-y divide-hairline p-0">
        {parseListRows(wordsOf(block, language, `${side}_lines`)).map((row) => (
          <li key={row.title} className="flex flex-col gap-1 py-4 wrap-anywhere">
            <span className="type-label font-semibold text-ink-heading">{row.title}</span>
            {row.words !== '' && <span className="type-meta text-ink-muted">{row.words}</span>}
          </li>
        ))}
      </ul>
      {link !== undefined && (
        <Link
          to={linkTo(link.address)}
          className="inline-flex min-h-6 w-fit items-center gap-2 type-label font-semibold text-link underline underline-offset-4"
        >
          {link.name}
          <ArrowRightIcon />
        </Link>
      )}
    </div>
  );
}

/**
 * Renders the block.
 *
 * @returns the section, named by its heading
 */
export function TwoListsBlock({ block, language }: TwoListsProps) {
  const headingId = useId();
  const body = wordsOf(block, language, 'body');
  return (
    <section aria-labelledby={headingId} className="flex flex-col gap-8 sm:gap-10">
      <div className="flex flex-col gap-4">
        <h2 id={headingId} className="m-0 type-h2 text-ink-heading sm:type-title lg:type-display">
          {wordsOf(block, language, 'heading')}
        </h2>
        {body !== '' && <p className="m-0 type-lead text-ink">{body}</p>}
      </div>
      <div className="grid gap-6 lg:grid-cols-2">
        <ListBox block={block} language={language} side="left" />
        <ListBox block={block} language={language} side="right" />
      </div>
    </section>
  );
}

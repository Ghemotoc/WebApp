/**
 * MoreLinksBlock: "More to try", one grey box above a page's last band with one to four links to
 * other public pages, each with what waits there (S1-E11-100; Robert, 23 Dec 2026: approved the
 * drawing "Top menu, footer and links"; a fourth link since S1-E20-22). Three in a row from 768 px,
 * four as two and two there and in one row from 1024 px, one under the other below it.
 * The whole of a link, its words included, can be pressed.
 * Who shows it: ToolBlockView. What it calls: parseMoreLinks, and useWebsiteLink so a visitor at
 * /ro stays in Romanian.
 */
import { useId } from 'react';
import { Link } from 'react-router';

import { ArrowRightIcon } from '@/components/icons/ArrowRightIcon';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { cn } from '@/lib/utils';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { parseMoreLinks } from '../../lib/moreLinkLines';

/**
 * Renders the box.
 *
 * @returns the section
 */
export function MoreLinksBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const headingId = useId();
  const linkTo = useWebsiteLink();
  const links = parseMoreLinks(wordsOf(block, language, 'links'));
  const columns = links.length > 3 ? 'md:grid-cols-2 lg:grid-cols-4' : 'md:grid-cols-3';
  return (
    <section
      aria-labelledby={headingId}
      className="flex flex-col gap-4 rounded-card bg-surface px-4 py-5 sm:p-8"
    >
      <h2 id={headingId} className="m-0 type-heading text-ink-heading">
        {wordsOf(block, language, 'heading')}
      </h2>
      <ul className={cn('m-0 grid list-none gap-6 p-0', columns)}>
        {links.map((link) => (
          <li key={link.address} className="min-w-0">
            <Link
              to={linkTo(link.address)}
              className="flex flex-col gap-1 text-ink no-underline wrap-anywhere"
            >
              <span className="inline-flex items-center gap-2 type-label font-semibold text-link underline underline-offset-4">
                {link.name}
                <ArrowRightIcon />
              </span>{' '}
              <span className="type-body">{link.words}</span>
            </Link>
          </li>
        ))}
      </ul>
    </section>
  );
}

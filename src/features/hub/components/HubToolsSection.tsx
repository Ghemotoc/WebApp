/**
 * HubToolsSection: "Tools for the next chapter" on the Home page (bundle CALM-7c; since CALM-9 the
 * dark Tools band of board A01, canvas comments approved by Robert on 23 Nov 2026).
 *
 * The band is the deep plum band the home page's writers' band uses (a solid box at night,
 * NIGHT-2). Its heading and "Guides" (which opens the Guides home, GUIDES-5) sit at the top in
 * the band's text colour. The prompt of the week's quote card sits on the left (the same card as on
 * the Writers' hub, HUBMATCH-1; it is a box of its own, so it needs no paper under it), with
 * "Draw inspiration from new and rising writers" under it in the same column (A01: the writers
 * moved here from a row of their own); the guides (and the next live session) sit on the right as
 * quiet rows on the band itself (HubToolsGuides; board A01, Robert's review of 25 Nov 2026). Under
 * 900 px the parts stack. With no prompt yet the card stays, with its one quiet line (HUBMATCH-5).
 * Who shows it: MemberHomePage. What it calls: HubPrompt, HubToolsGuides and RisingWritersList.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { RisingWritersList } from '@/features/discovery/components/RisingWritersList';
import { guidesHomePath } from '@/features/guides/lib/guideAddresses';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { cn } from '@/lib/utils';

import { useHubTranslation } from '../registerHubTranslations';

import { HubToolsGuides } from './HubToolsGuides';
import { HubPrompt } from './HubPrompt';

/**
 * Renders the section.
 *
 * @param props.now - today, for the prompt's days left
 * @returns the section
 */
export function HubToolsSection({ now }: { now: Date }) {
  const { t } = useHubTranslation();
  const linkTo = useWebsiteLink();
  return (
    <section
      aria-labelledby="hub-tools-heading"
      className="flex flex-col gap-6 rounded-card bg-primary glass-band-deep p-4 lg:p-8"
    >
      {/* Step 1: the heading and the Guides link, in the band's own text colour. */}
      <div className="flex items-center justify-between gap-4">
        <h2 id="hub-tools-heading" className="m-0 max-w-[20ch] type-display text-on-primary">
          {t('hub.tools.heading')}
        </h2>
        {/* "Guides" opens the Guides home (GUIDES-5). */}
        <Link
          to={linkTo(guidesHomePath)}
          className={cn(buttonClassName({ variant: 'text' }), 'text-on-primary')}
        >
          {t('hub.tools.guidesLink')}
        </Link>
      </div>
      {/* Step 2: the prompt card with the writers under it, and the guides as rows. The card is
          always there (empty or not, HUBMATCH-5), so the two columns always show. */}
      <div className="grid items-start gap-8 min-[900px]:grid-cols-[minmax(0,1fr)_minmax(0,1.1fr)]">
        <div className="flex flex-col gap-8">
          <HubPrompt now={now} headingLevel="h3" />
          <RisingWritersList tone="band" headingId="hub-writers-heading" />
        </div>
        <HubToolsGuides />
      </div>
    </section>
  );
}

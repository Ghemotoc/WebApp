/**
 * GuidesRoutes: every Guides page under one address, "/guides/…" (English) or "/<language>/guides/…" (LANG-1) (stories
 * GUIDES-2 and GUIDES-3; boards A11 to A15).
 *
 * Why one route: the router's list of pages ships in the first script every reader downloads,
 * and the chapter reader has a script budget (e2e/reader-performance.spec.ts, S1-E4-01b). One
 * "guides/*" entry there keeps that first download small. The rest of the address is read by
 * lib/guidesSplat.ts rather than by nested routes, whose code would land in that first script
 * too. The four pages share almost all their code, so loading them together costs nothing.
 * The pages: the Guides home, an author's page ("authors" is never an area's address,
 * cms_entry_problem()), an area and one guide; any other address says the guide isn't here. A guide
 * that became part of another one opens that one (S1-E11-69).
 * Who shows it: the router, for "guides/*" at each place. What it calls: guidesPageOf and the four
 * pages.
 */
import { Navigate, useParams } from 'react-router';

import { PageContainer } from '@/components/ui/PageContainer';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';

import { guidesPageOf } from '../lib/guidesSplat';
import { guidePathOfMovedGuide } from '../lib/movedHelpPages';
import { GuideAreaPage } from './GuideAreaPage';
import { GuideAuthorPage } from './GuideAuthorPage';
import { GuideMissing } from './GuideMissing';
import { GuidePage } from './GuidePage';
import { GuidesHomePage } from './GuidesHomePage';

/**
 * Picks the Guides page for the rest of the address.
 *
 * @returns the page, or the forward to the guide a moved one became part of
 */
export function GuidesRoutes() {
  const choice = guidesPageOf(useParams()['*'] ?? '');
  const linkTo = useWebsiteLink();
  // Step 1: an address no Guides page has.
  if (choice === null) {
    return (
      <PageContainer narrow className="flex flex-col gap-8 pt-8 pb-16">
        <GuideMissing readFailed={false} />
      </PageContainer>
    );
  }
  // Step 2: a guide that is part of another one now. The server forwards the same address with a
  // 301; this is for a link followed inside the app.
  const movedTo =
    choice.page === 'guide' ? guidePathOfMovedGuide(choice.areaKey, choice.guideKey) : null;
  if (movedTo !== null) return <Navigate replace to={linkTo(movedTo)} />;
  // Step 3: the page the address asks for, keyed so a new address starts it afresh.
  switch (choice.page) {
    case 'home':
      return <GuidesHomePage />;
    case 'author':
      return <GuideAuthorPage key={choice.authorKey} authorKey={choice.authorKey} />;
    case 'area':
      return <GuideAreaPage key={choice.areaKey} areaKey={choice.areaKey} />;
    case 'guide':
      return (
        <GuidePage
          key={`${choice.areaKey}/${choice.guideKey}`}
          areaKey={choice.areaKey}
          guideKey={choice.guideKey}
        />
      );
  }
}

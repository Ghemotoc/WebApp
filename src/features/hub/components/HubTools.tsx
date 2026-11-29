/**
 * HubTools: "Tools" on the Writers' hub (bundle G9 WRITING; since user story 1.3 drawn as plain
 * rows in the side column, board A03-WritersHub; rows and lines as the board words them since
 * HUBMATCH-3, Robert, 28 Nov 2026).
 *
 * Story Atlas, Cover in Canva, Writing and Export, each a title with one line under it. The board's
 * third row is "Word goals" (daily and monthly targets), which isn't built yet: the writing month's
 * goal is fixed. Until it is, that place keeps the live Writing row (stories, drafts and statistics).
 * Cover in Canva opens /write, because a Canva cover always belongs to one story: the writer picks
 * the story there and "Design it in Canva" opens the blank cover-sized design (S1-E3-12).
 * Who shows it: WritersHubPage. What it calls: HubRows.
 */
import { useHubTranslation } from '../registerHubTranslations';

import { HubRows, type HubRow } from './HubRows';

/** One tool: where it goes and its locale key. */
interface HubTool {
  href: string;
  key: 'atlas' | 'canva' | 'write' | 'download';
}

/** The tools, in the board's order. */
const hubTools: HubTool[] = [
  { href: '/plan', key: 'atlas' },
  { href: '/write', key: 'canva' },
  // The board's "Word goals" place: kept live as Writing until word goals are built.
  { href: '/write', key: 'write' },
  { href: '/settings#download-my-stories', key: 'download' },
];

/**
 * Renders the tools.
 *
 * @returns the section
 */
export function HubTools() {
  const { t } = useHubTranslation();
  const rows: HubRow[] = hubTools.map((tool) => ({
    key: tool.key,
    title: t(`hub.tools.${tool.key}Title`),
    href: tool.href,
    facts: [{ text: t(`hub.tools.${tool.key}Line`) }],
  }));
  return <HubRows headingId="hub-tools" heading={t('hub.tools.eyebrow')} rows={rows} />;
}

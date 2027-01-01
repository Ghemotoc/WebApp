/**
 * HubTools: "Tools" on the Writers' hub (bundle G9 WRITING; rows and lines as the board words them
 * since HUBMATCH-3, Robert, 28 Nov 2026; since NEWLOOK-3c a box in the side column with a line
 * icon in a round lilac spot on each row, board A03 of the website new look, kit .since).
 *
 * Story Atlas, Cover in Canva, Word goals and Export, each a title with one line under it, as board
 * A03 words them. Word goals opens Settings › Writing days (board J34), where the writer sets the
 * weekly target of writing days and the writing month's goal (NEWLOOK-3c). Cover in Canva opens
 * /write, because a Canva cover always belongs to one story: the writer picks the story there and "Design it in Canva" opens the blank cover-sized design (S1-E3-12).
 * The Canva row shows only while canva_covers is on, like the button it leads to (S1-E21-02).
 * Who shows it: WritersHubPage. What it calls: useFeatureFlags and HubRows.
 */
import type { ActionIconName } from '@/components/icons/ActionIcon';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import { writingDaysSettingsPath } from '../api/writingDays';
import { useHubTranslation } from '../registerHubTranslations';

import { HubRows, type HubRow } from './HubRows';

/** One tool: where it goes and its locale key. */
interface HubTool {
  href: string;
  key: 'atlas' | 'canva' | 'goals' | 'download';
  /** The line icon in the row's round spot (board A03). */
  icon: ActionIconName;
}

/** The tools, in the board's order. */
const hubTools: HubTool[] = [
  { href: '/plan', key: 'atlas', icon: 'map' },
  { href: '/write', key: 'canva', icon: 'picture' },
  // Board A03 links Word goals to board J34, Settings › Reading and writing › Writing days.
  { href: writingDaysSettingsPath, key: 'goals', icon: 'target' },
  { href: '/settings#download-my-stories', key: 'download', icon: 'download' },
];

/**
 * Renders the tools.
 *
 * @returns the section
 */
export function HubTools() {
  const { t } = useHubTranslation();
  const { isOn } = useFeatureFlags();
  const isCanvaOn = isOn('canva_covers', false);
  const shownTools = hubTools.filter((tool) => tool.key !== 'canva' || isCanvaOn);
  const rows: HubRow[] = shownTools.map((tool) => ({
    key: tool.key,
    title: t(`hub.tools.${tool.key}Title`),
    href: tool.href,
    facts: [{ text: t(`hub.tools.${tool.key}Line`) }],
    icon: tool.icon,
  }));
  return <HubRows headingId="hub-tools" heading={t('hub.tools.eyebrow')} rows={rows} size="side" />;
}

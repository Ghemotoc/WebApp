/**
 * ChapterBarMenu: the three dots at the end of the reader's bar on a phone (S1-E4-16; DESIGN,
 * 1 January 2027).
 *
 * Under 600 px the bar has room for Story, Aa, Contents and one more button, in every language. So
 * Report, and Characters in a play, are lines in this menu there. From 600 px they are buttons in
 * the bar and this menu is hidden. A chapter with neither shows no dots.
 * Who shows it: ChapterBar. What it calls: MenuButton (the top bar's menu, with its keys; the
 * reader has it already, and MoreMenu would bring every action icon with it, 15 KB) and the
 * reporting feature's useReportOpening and ReportDialogPlace.
 */
import { useTranslation } from 'react-i18next';

import { StoryIcon } from '@/components/icons/StoryIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { MenuButton, type MenuButtonItem } from '@/components/ui/MenuButton';
import { ReportDialogPlace } from '@/features/reporting/components/ReportDialogPlace';
import { useReportOpening } from '@/features/reporting/hooks/useReportOpening';

import type { ReaderChapter } from '../api/chapter';

import { chapterBarMenuId, type ChapterCharactersControlProps } from './ChapterCharactersControl';

/** What the menu needs. */
export interface ChapterBarMenuProps {
  chapter: ReaderChapter;
  /** What is reported, in words ("Chapter 3 of The Lantern"), or null when Report is left out. */
  reportLabel: string | null;
  /** Characters' state and what it does, or null for anything but a play with a cast. */
  characters: ChapterCharactersControlProps | null;
}

/**
 * Renders the three dots, the menu and the report dialog.
 *
 * @param props - the chapter and what the menu holds
 * @returns the menu button on phones, or nothing when the menu would be empty
 */
export function ChapterBarMenu({ chapter, reportLabel, characters }: ChapterBarMenuProps) {
  const { t } = useTranslation('reading');
  const { t: tCommon } = useTranslation();
  const report = useReportOpening();
  // Step 1: the lines, in the order of the buttons they stand for.
  const items: MenuButtonItem[] = [];
  if (characters !== null) {
    items.push({
      key: 'characters',
      label: t('play.charactersButton'),
      onSelect: characters.onToggle,
    });
  }
  if (reportLabel !== null) {
    items.push({ key: 'report', label: tCommon('actions.report'), onSelect: report.open });
  }
  if (items.length === 0) return null;
  // Step 2: the dots. A press on them can clear the selected text, which a report may need.
  return (
    <div
      id={chapterBarMenuId}
      className="min-[600px]:hidden"
      onPointerDownCapture={report.rememberPassage}
    >
      <MenuButton
        label={t('reader.moreFor', { title: chapter.story.title })}
        isLabelTheButtonName
        items={items}
        align="end"
        fitsItsWords
        triggerClassName={buttonClassName({ variant: 'secondary', size: 'md' }, 'size-11 px-0')}
      >
        <StoryIcon name="more" size={20} />
      </MenuButton>
      {reportLabel !== null && (
        <ReportDialogPlace
          opening={report}
          itemType="chapter"
          itemReference={chapter.id}
          itemLabel={reportLabel}
        />
      )}
    </div>
  );
}

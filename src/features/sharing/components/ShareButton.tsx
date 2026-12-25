/**
 * ShareButton: "Share" at the end of a chapter (story S1-E4-05; boards 3.5 Reader and 3.6 Share).
 * Since NEWLOOK-5b it is the new look's tiny quiet button (24 px, kit btn-xs) at the end of the
 * meta line under the chapter's row: boards B02, B05 and B06 draw no Share in the reader, so it
 * keeps S1-E4-05 without taking a place in the row (docs/board-fixes.md).
 *
 * What it does (first criterion): on a phone or tablet whose browser has a share menu, it opens
 * the system share sheet; on a computer it copies the link and opens "Share this chapter", which
 * says it was copied. The link is the chapter's public address, plus the sharer's language when it
 * isn't English (S1-E18-35), with no sharer and no tracking code (second
 * criterion, lib/shareLink.ts). Each share adds one to the chapter's share total for the ranking,
 * never who shared (third criterion; record_chapter_share()).
 * Cancelling the system sheet is not a share and isn't counted.
 * Who uses it: ChapterEnd. What it calls: lib/shareLink.ts, lib/clipboard.ts, then (fetched
 * after the share, for the reader's 40 KB script budget) lib/countShare.ts →
 * record_chapter_share() and, on a computer, LoadedShareDialog.
 */
import { lazy, Suspense, useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { chapterPhrase } from '@/lib/chapter-kinds';
import type { ChapterAddress } from '../api/sharing';
import { copyText } from '../lib/clipboard';
import type { SharedChapter } from '../lib/sharedChapter';
import { chapterShareLink } from '../lib/shareLink';
import { prefersSystemShare, shareWithSystem } from '../lib/systemShare';
import { registerSharingTranslations } from '../registerSharingTranslations';

/** The dialog with its texts, fetched the first time it opens. */
const LoadedShareDialog = lazy(async () => {
  const module = await import('./LoadedShareDialog');
  return { default: module.LoadedShareDialog };
});

/**
 * Counts a share: fetches the counting code after the share, so it stays out of the reader's
 * script budget (lib/countShare.ts).
 *
 * @param address - the chapter
 * @param method - how it was shared, for the analytics event
 */
function countShare(address: ChapterAddress, method: 'copy_link' | 'share_sheet') {
  void import('../lib/countShare').then((module) => module.countShare(address, method));
}

/**
 * Renders the button and, on a computer, the dialog.
 *
 * @returns the button and the dialog once opened
 */
export function ShareButton({ chapter }: { chapter: SharedChapter }) {
  const { t, i18n } = useTranslation('sharing');
  registerSharingTranslations(i18n);
  const [isOpen, setIsOpen] = useState(false);
  const [wasCopied, setWasCopied] = useState<boolean | null>(null);
  const link = chapterShareLink(chapter.address);

  /** Shares with the system sheet on a phone, or copies the link and opens the dialog. */
  async function share() {
    if (prefersSystemShare()) {
      try {
        if (await shareWithSystem(chapter.storyTitle, link))
          countShare(chapter.address, 'share_sheet');
        return;
      } catch (error) {
        // The sheet failed (not cancelled): fall back to copying, as on a computer.
        console.warn('The system share sheet failed.', error);
      }
    }
    const copied = await copyText(link);
    if (copied) countShare(chapter.address, 'copy_link');
    setWasCopied(copied);
    setIsOpen(true);
  }

  return (
    <>
      <Button
        variant="secondary"
        size="tiny"
        aria-haspopup="dialog"
        aria-label={chapterPhrase(t, chapter.place, {
          numbered: 'button.buttonLabel',
          named: 'button.buttonLabelNamed',
        })}
        onClick={() => void share()}
      >
        {t('button.button')}
      </Button>
      {wasCopied !== null && (
        <Suspense fallback={null}>
          <LoadedShareDialog
            key={String(isOpen)}
            isOpen={isOpen}
            onClose={() => setIsOpen(false)}
            chapter={chapter}
            wasCopied={wasCopied}
          />
        </Suspense>
      )}
    </>
  );
}

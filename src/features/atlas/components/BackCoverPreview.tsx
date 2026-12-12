/**
 * BackCoverPreview: "Back cover" in the side column of the Marketing page (story S1-E17-29: "when
 * I open the preview, then the title, logline, blurb and comps are laid out like a book's back
 * cover, as real text"; redrawn by user stories bundle 6, story 6.13, and NEWLOOK-8b, board E32:
 * "The side column shows the back cover as it would print: a 2:3 plum card with the title,
 * logline, blurb and comparable titles in white, and Download PNG under it"; "Back cover shows and
 * hides the preview").
 *
 * The eyebrow "Back cover" is the button that shows and hides the card (aria-expanded; open at
 * first). The card is Revolver with white words: the title as a kicker, the logline in the
 * reading font as the line that sells it, the blurb, then at the foot "For readers of" with the
 * comparable titles and the writer's pen name with the product's name (GAPS-2b). All of it is
 * real HTML text, never a picture, so it reads aloud and zooms (Architecture 1.1 principle 8);
 * "Download PNG" draws the same words into a file (lib/backCoverPng.ts). Empty parts are left
 * out, with a plain line when there is nothing to show yet.
 * Who uses it: MarketingPage (the AtlasFrame side column). What it calls: downloadBackCoverPng;
 * the page passes the saved text.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';

import { downloadBackCoverPng } from '../lib/backCoverPng';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the back cover shows. */
export interface BackCoverText {
  title: string;
  logline: string;
  blurb: string;
  comparableTitles: string;
  /** The writer's pen name (or username), or '' while it isn't known. */
  writerName: string;
}

/**
 * The card itself, as board E32 draws it (.backc): at least 2:3, 24 px by 22 px inside, its parts
 * 12 px apart, the foot pushed to the bottom.
 *
 * @returns a figure named by the story's title
 */
function BackCover({ text }: { text: BackCoverText }) {
  const { t } = useAtlasTranslation();
  const hasWords = text.logline !== '' || text.blurb !== '' || text.comparableTitles !== '';
  return (
    <figure
      aria-labelledby="atlas-back-cover-title"
      data-testid="atlas-back-cover"
      className="m-0 flex aspect-[2/3] min-w-0 flex-col gap-3 rounded-field bg-(--band-plum-from) px-5 py-6 text-(--band-text) shadow-cover"
    >
      <p id="atlas-back-cover-title" className="m-0 eyebrow-type break-words text-(--band-text)">
        {text.title}
      </p>
      {text.logline !== '' && (
        <p className="m-0 font-[family-name:var(--font-story)] type-long break-words whitespace-pre-line">
          {text.logline}
        </p>
      )}
      {text.blurb !== '' && (
        <p className="m-0 type-body break-words whitespace-pre-line">{text.blurb}</p>
      )}
      {!hasWords && <p className="m-0 type-body">{t('marketing.backCover.empty')}</p>}
      {/* The foot sits at the bottom of the card, as on a printed back cover. */}
      <div className="mt-auto flex flex-col gap-3">
        {text.comparableTitles !== '' && (
          <p className="m-0 type-meta break-words whitespace-pre-line text-(--band-text)">
            <b className="font-semibold">{t('marketing.backCover.forReadersOf')}</b>{' '}
            {text.comparableTitles}
          </p>
        )}
        {text.writerName !== '' && (
          <p
            data-testid="atlas-back-cover-byline"
            className="m-0 type-meta break-words text-(--band-text)"
          >
            {t('marketing.backCover.byline', { name: text.writerName })}
          </p>
        )}
      </div>
    </figure>
  );
}

/**
 * "Download PNG" under the card, with a plain message when the browser can't draw the file.
 *
 * @returns the button and its message
 */
function BackCoverDownload({ text, slug }: { text: BackCoverText; slug: string }) {
  const { t } = useAtlasTranslation();
  const [hasFailed, setHasFailed] = useState(false);

  /** Draws the card's words into a PNG file and starts the download. */
  async function download() {
    setHasFailed(false);
    const words = {
      title: text.title,
      logline: text.logline,
      blurb: text.blurb,
      forReadersOf: t('marketing.backCover.forReadersOf'),
      comparableTitles: text.comparableTitles,
      byline:
        text.writerName === '' ? '' : t('marketing.backCover.byline', { name: text.writerName }),
    };
    await downloadBackCoverPng(words, `${slug}-back-cover.png`).catch(() => setHasFailed(true));
  }

  return (
    <>
      <Button
        variant="secondary"
        size="small"
        className="self-start"
        onClick={() => void download()}
      >
        <ActionIcon name="download" size={18} />
        {t('marketing.backCover.downloadPng')}
      </Button>
      <div aria-live="polite">
        {hasFailed && <Notice tone="error">{t('marketing.backCover.downloadFailed')}</Notice>}
      </div>
    </>
  );
}

/**
 * Renders the eyebrow button, the card and its download.
 *
 * @param text - what the card shows
 * @param slug - the story's address, for the file's name
 * @returns a section named "Back cover"
 */
export function BackCoverPreview({ text, slug }: { text: BackCoverText; slug: string }) {
  const { t } = useAtlasTranslation();
  const [isOpen, setIsOpen] = useState(true);
  return (
    <section aria-labelledby="atlas-back-cover-heading" className="flex min-w-0 flex-col gap-3">
      <h2 id="atlas-back-cover-heading" className="m-0">
        <button
          type="button"
          className="eyebrow min-h-6 cursor-pointer border-0 bg-transparent p-0 text-left"
          aria-expanded={isOpen}
          aria-controls="atlas-back-cover-panel"
          onClick={() => setIsOpen(!isOpen)}
        >
          {t('marketing.backCover.toggle')}
        </button>
      </h2>
      <div id="atlas-back-cover-panel" className="flex flex-col gap-3" hidden={!isOpen}>
        {isOpen && <BackCover text={text} />}
        {isOpen && <BackCoverDownload text={text} slug={slug} />}
      </div>
    </section>
  );
}

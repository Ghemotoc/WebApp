/**
 * AtlasDownloadForm: the inside of "Download the Atlas" (story PREMIUM-3; Robert, 30 Nov 2026;
 * board E43).
 *
 * What (This book or Whole series, only when the story is in a series), the parts (all ticked to
 * start with), Pictures and Private notes (both on), the "Free while we test" notice, the line
 * naming the file ("… made on this device. <the product> keeps no copy."), then Download PDF and
 * Cancel. Download PDF never greys out: with no part ticked it says so; while the file is being
 * made it waits. A free writer once premium closes sees the Premium note instead (board E44).
 * Who uses it: AtlasDownloadDialog. What it calls: useAtlasDownload, AtlasDownloadScope,
 * AtlasDownloadParts, AtlasDownloadSwitches, PremiumTestNotice and PremiumNote.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { brand } from '@/config/brand';
import { PremiumNote } from '@/features/premium/components/PremiumNote';
import { PremiumTestNotice } from '@/features/premium/components/PremiumTestNotice';

import { useAtlasDownload, type AtlasDownloadState } from '../hooks/useAtlasDownload';
import { atlasPdfFileName, atlasPdfParts, type AtlasPdfPart } from '../lib/atlasPdfPlan';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasDownloadParts, atlasDownloadPartsId } from './AtlasDownloadParts';
import { AtlasDownloadScope } from './AtlasDownloadScope';
import { AtlasDownloadSwitches } from './AtlasDownloadSwitches';

/** What the form needs. */
interface AtlasDownloadFormProps {
  storySlug: string;
  bookTitle: string;
  /** The story's series, or null when it is in none. */
  seriesName: string | null;
  /** How many books the series holds (0 for a story in none). */
  seriesBookCount: number;
  /** Show the "Free while we test" notice (premium open to everyone). */
  isOpenToAll: boolean;
  onCancel: () => void;
}

/** How the last press went: the saved file's name, a plain failure or the Premium note. */
function AtlasDownloadOutcome({ state }: { state: AtlasDownloadState }) {
  const { t } = useAtlasTranslation();
  return (
    <div aria-live="polite">
      {state.kind === 'saved' && (
        <Notice tone="success">{t('download.saved', { fileName: state.fileName })}</Notice>
      )}
      {state.kind === 'failed' && <Notice tone="error">{t('download.failed')}</Notice>}
      {state.kind === 'premium' && <PremiumNote sentence={t('download.premiumNote')} />}
    </div>
  );
}

/**
 * The form's choices and its submit: at least one part, then the file.
 *
 * @param storySlug - the story whose Atlas is open
 * @param seriesName - its series, or null; a series starts on "Whole series", as board E43 shows
 * @returns the choices, their setters, the parts problem, the download state and submit()
 */
function useAtlasDownloadForm(storySlug: string, seriesName: string | null) {
  const { t } = useAtlasTranslation();
  const downloader = useAtlasDownload(storySlug);
  const [wholeSeries, setWholeSeries] = useState(seriesName !== null);
  const [parts, setParts] = useState<AtlasPdfPart[]>([...atlasPdfParts]);
  const [withPictures, setWithPictures] = useState(true);
  const [withPrivate, setWithPrivate] = useState(true);
  const [partsProblem, setPartsProblem] = useState<string | null>(null);

  /** Checks a part is ticked (and says so beside the parts if not), then makes the file. */
  function submit() {
    if (parts.length === 0) {
      setPartsProblem(t('download.partsRequired'));
      document.getElementById(atlasDownloadPartsId)?.focus();
      return;
    }
    setPartsProblem(null);
    const isWholeSeries = wholeSeries && seriesName !== null;
    void downloader.download({ parts, withPictures, withPrivate, wholeSeries: isWholeSeries });
  }

  return {
    ...downloader,
    choices: { wholeSeries, parts, withPictures, withPrivate },
    setters: { setWholeSeries, setParts, setWithPictures, setWithPrivate },
    partsProblem,
    submit,
  };
}

/**
 * Renders the form.
 *
 * @returns the form
 */
export function AtlasDownloadForm(props: AtlasDownloadFormProps) {
  const { t } = useAtlasTranslation();
  const form = useAtlasDownloadForm(props.storySlug, props.seriesName);
  const { choices, setters } = form;
  const fileTitle = choices.wholeSeries ? (props.seriesName ?? props.bookTitle) : props.bookTitle;
  const fileName = atlasPdfFileName(fileTitle, form.atlasWord, form.today);
  return (
    <form
      className="flex min-w-0 flex-col gap-4"
      onSubmit={(event) => {
        event.preventDefault();
        form.submit();
      }}
    >
      {props.seriesName !== null && (
        <AtlasDownloadScope
          bookTitle={props.bookTitle}
          seriesName={props.seriesName}
          bookCount={props.seriesBookCount}
          wholeSeries={choices.wholeSeries}
          onChange={setters.setWholeSeries}
        />
      )}
      <AtlasDownloadParts
        chosen={choices.parts}
        onChange={setters.setParts}
        problem={form.partsProblem}
      />
      <AtlasDownloadSwitches
        withPictures={choices.withPictures}
        onPicturesChange={setters.setWithPictures}
        withPrivate={choices.withPrivate}
        onPrivateChange={setters.setWithPrivate}
      />
      {props.isOpenToAll && <PremiumTestNotice sentence={t('download.premiumSentence')} />}
      <p className="m-0 type-body text-ink">
        {t('download.fileLine', { fileName, brand: brand.productName })}
      </p>
      <ButtonRow>
        <Button type="submit" disabled={form.state.kind === 'making'}>
          <ActionIcon name="download" />
          {form.state.kind === 'making' ? t('download.making') : t('download.submit')}
        </Button>
        <Button variant="secondary" onClick={props.onCancel}>
          {t('download.cancel')}
        </Button>
      </ButtonRow>
      <AtlasDownloadOutcome state={form.state} />
    </form>
  );
}

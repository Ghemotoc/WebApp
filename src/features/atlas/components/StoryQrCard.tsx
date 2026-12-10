/**
 * StoryQrCard: "QR code" on the Marketing page (bundle G10c3; redrawn by user stories bundle 6,
 * story 6.13, board E32: "QR code: pick where it goes (the story page; the story's world when it
 * is shared; the profile), then Download PNG or SVG. It works only while the story is published").
 *
 * A white box in the side column, as board E32 draws it (NEWLOOK-8b): the heading, the line
 * saying what it is for, "Where it takes people" as radio buttons, the code in its own white
 * frame, the address it holds (who can open it in an "i"), and the small quiet "Download PNG" and
 * "Download SVG" with their icons. The code is drawn in the browser
 * the moment a place is picked, so there is no separate "Create" step, and nothing is stored or
 * counted (rule 7). The address comes from the brand settings, never a hard-coded domain.
 * Who uses it: MarketingPage. What it calls: lib/storyQr.ts, lib/downloadQr.ts, useMyNames (the
 * username), usePlanVisibility (whether the story's world is shared), FilterRadios and
 * InfoTooltip.
 */
import { useMemo, useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { brand } from '@/config/brand';
import { useMyNames } from '@/features/account/hooks/useMyNames';
import { FilterRadios } from '@/features/search/components/FilterRadios';
import { qrModulesFor, qrPathFor } from '@/features/spaces/lib/qrModules';

import { usePlanVisibility } from '../hooks/usePlanVisibility';
import { downloadQrPng, downloadQrSvg } from '../lib/downloadQr';
import {
  qrChoices,
  qrFileName,
  qrInk,
  qrQuietZone,
  qrSvgFile,
  type QrChoice,
  type QrDestination,
} from '../lib/storyQr';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** The choices for this story and writer, read from what is already loaded. */
function useQrChoices(slug: string): QrChoice[] {
  const { names } = useMyNames();
  const { visibility } = usePlanVisibility(slug);
  const handle = names?.handle ?? null;
  const isWorldShared = visibility?.areas.includes('bible') ?? false;
  return qrChoices(slug, handle === '' ? null : handle, isWorldShared);
}

/** The code on white, 148 px as board E32 draws it; the address is written beside it. */
function QrFigure({ address, path }: { address: string; path: string }) {
  const { t } = useAtlasTranslation();
  // Working the code out takes a few milliseconds; do it once per address.
  const drawing = useMemo(() => {
    const modules = qrModulesFor(address);
    return { size: modules.length + qrQuietZone * 2, path: qrPathFor(modules, qrQuietZone) };
  }, [address]);
  return (
    // White whatever the theme: scanners need dark squares on a light ground. The quiet zone
    // is drawn inside the picture; board E32's frame (.qrw) adds 12 px of white around it.
    <div className="grid justify-items-center rounded-field border border-border bg-white p-3">
      <svg
        role="img"
        aria-label={t('marketing.qr.codeLabel', { path })}
        viewBox={`0 0 ${drawing.size} ${drawing.size}`}
        shapeRendering="crispEdges"
        data-testid="atlas-story-qr"
        className="size-42 shrink-0"
      >
        <rect width={drawing.size} height={drawing.size} fill="#fff" />
        <path d={drawing.path} fill={qrInk} />
      </svg>
    </div>
  );
}

/** "Download PNG" and "Download SVG"; a browser that can't draw the PNG gets a plain message. */
function QrDownloads({
  address,
  fileBase,
}: {
  address: string;
  fileBase: (kind: 'png' | 'svg') => string;
}) {
  const { t } = useAtlasTranslation();
  const [hasFailed, setHasFailed] = useState(false);

  /** Makes the file in the browser and starts the download. */
  async function download(kind: 'png' | 'svg') {
    setHasFailed(false);
    if (kind === 'svg') return downloadQrSvg(qrSvgFile(address), fileBase(kind));
    await downloadQrPng(qrSvgFile(address), fileBase(kind)).catch(() => setHasFailed(true));
  }

  return (
    <>
      <div className="flex flex-wrap items-center gap-2">
        <Button variant="secondary" size="small" onClick={() => void download('png')}>
          <ActionIcon name="download" size={18} />
          {t('marketing.qr.downloadPng')}
        </Button>
        <Button variant="secondary" size="small" onClick={() => void download('svg')}>
          <ActionIcon name="download" size={18} />
          {t('marketing.qr.downloadSvg')}
        </Button>
      </div>
      <div aria-live="polite">
        {hasFailed && <Notice tone="error">{t('marketing.qr.failed')}</Notice>}
      </div>
    </>
  );
}

/**
 * Renders the section.
 *
 * @param props.slug - the story's slug
 * @returns the "QR code" section
 */
export function StoryQrCard({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  const choices = useQrChoices(slug);
  const [picked, setPicked] = useState<QrDestination>('story');
  // A place that stops being offered (the world made private) falls back to the story page.
  const choice = choices.find((candidate) => candidate.destination === picked) ?? choices[0];
  if (choice === undefined) return null;
  const address = `${brand.siteUrl}${choice.path}`;

  return (
    <section
      aria-labelledby="atlas-story-qr-heading"
      className="flex min-w-0 flex-col gap-3 rounded-card border border-border bg-editor-paper p-6"
    >
      <h2 id="atlas-story-qr-heading" className="m-0 font-heading type-subheading text-ink-heading">
        {t('marketing.qr.heading')}
      </h2>
      {/* Who can open the link sits in the "i" after the line (Robert, 10 Dec 2026: "use the i
          when possible"), so the address below keeps one line as board E32 draws it. */}
      <div className="flex items-start gap-2">
        <p className="m-0 type-meta text-ink-muted">{t('marketing.qr.hint')}</p>
        <InfoTooltip
          tooltipId="atlas-story-qr-who"
          buttonLabel={t('marketing.qr.whoCanOpenLabel')}
          text={t('marketing.qr.whoCanOpen')}
          isSmall
        />
      </div>
      <FilterRadios
        legend={t('marketing.qr.destination')}
        choices={choices.map((option) => ({
          value: option.destination,
          label: t(`marketing.qr.destinations.${option.destination}`),
        }))}
        value={choice.destination}
        onChoose={(value) =>
          setPicked(choices.find((option) => option.destination === value)?.destination ?? 'story')
        }
      />
      <QrFigure address={address} path={choice.path} />
      {/* The address the code holds, without "https://", as board E32 writes it. */}
      <p data-testid="atlas-story-qr-address" className="m-0 type-meta break-words text-ink-muted">
        {`${brand.siteDomain}${choice.path}`}
      </p>
      <QrDownloads
        address={address}
        fileBase={(kind) => qrFileName(slug, choice.destination, kind)}
      />
    </section>
  );
}

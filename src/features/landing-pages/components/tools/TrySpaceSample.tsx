/**
 * TrySpaceSample: the working part of the Book clubs page's try box (S1-E11-98). The parts are the
 * spaces' own: the banner swatches of Create a space (SpaceBannerChoice), the banner, the meta line
 * and the rules card of a space's page, and the same words beside the join button. So the box can't
 * show something a space doesn't do. It shows no member count: nobody has joined it.
 *
 * Name, color and way to join live in this tab only (useTriedValue): they stay when the language
 * changes and are gone after a reload. "Join space" only changes this box.
 * Who shows it: TrySpaceBlock (a lazy chunk). What it calls: the spaces feature's own components
 * and SampleSpaceJoin.
 */
import { useId } from 'react';

import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { TextInput } from '@/components/ui/TextInput';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { spaceBanners, type SpaceBanner, type SpaceJoining } from '@/features/spaces/api/spaces';
import { SpaceBannerBand } from '@/features/spaces/components/SpaceBannerBand';
import { SpaceBannerChoice } from '@/features/spaces/components/SpaceBannerChoice';
import { SpaceFacts, type SpaceFactFields } from '@/features/spaces/components/SpaceFacts';
import { SpaceRulesCard } from '@/features/spaces/components/SpaceRulesCard';
import { useSpacesTranslation } from '@/features/spaces/registerSpacesTranslations';

import { useTriedValue } from '../../hooks/useTriedValue';
import type { SampleThread } from '../../lib/spaceLines';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

import { SampleSpaceJoin } from './SampleSpaceJoin';

/** The longest name a space can have, as on Create a space. */
const longestName = 60;

/** What the meta line says of the sample: an open space with a new space's usual settings. */
const sampleFacts: SpaceFactFields = {
  kind: 'open',
  isLocked: false,
  readers: 'everybody',
  ageGroup: '16_plus',
  posting: 'members',
};

/** What the box needs: its key in this tab's memory and its words, from the CMS. */
interface TrySpaceSampleProps {
  sampleKey: string;
  exampleName: string;
  ownerName: string;
  description: string;
  threads: readonly SampleThread[];
  rules: string[];
}

/** What the visitor chose, and the functions that change it. */
interface TriedSpace {
  name: string;
  setName: (name: string) => void;
  banner: SpaceBanner;
  setBanner: (banner: SpaceBanner) => void;
  joining: SpaceJoining;
  setJoining: (joining: SpaceJoining) => void;
}

/**
 * The visitor's choices, kept for this tab.
 *
 * @param sampleKey - the box's key in this tab's memory
 * @param exampleName - the name the box opens with
 * @returns the choices and their setters
 */
function useTriedSpace(sampleKey: string, exampleName: string): TriedSpace {
  const [name, setName] = useTriedValue(`${sampleKey}-name`, exampleName);
  const [storedBanner, setBanner] = useTriedValue(`${sampleKey}-banner`, 'lilac');
  const [storedJoining, setJoining] = useTriedValue(`${sampleKey}-joining`, 'open');
  return {
    name,
    setName,
    banner: spaceBanners.find((known) => known === storedBanner) ?? 'lilac',
    setBanner,
    joining: storedJoining === 'approve' ? 'approve' : 'open',
    setJoining,
  };
}

/**
 * The name, the banner color and how people join.
 *
 * @returns the three choices, one under the other
 */
function SpaceChoices({ space }: { space: TriedSpace }) {
  const { t: tPage } = useLandingPageTranslation();
  const { t } = useSpacesTranslation();
  return (
    <div className="flex min-w-0 flex-col gap-6">
      <TextInput
        id="sample-space-name"
        label={tPage('trySpace.name')}
        value={space.name}
        maxLength={longestName}
        autoComplete="off"
        onChange={(event) => space.setName(event.target.value)}
      />
      <SpaceBannerChoice
        value={space.banner}
        onChange={space.setBanner}
        legend={tPage('trySpace.banner')}
        hasPictureHints={false}
      />
      <SegmentedControl
        legend={t('form.joining')}
        name="sample-space-joining"
        options={[
          { value: 'open', label: tPage('trySpace.atOnce') },
          { value: 'approve', label: tPage('trySpace.byRequest') },
        ]}
        value={space.joining}
        onChange={space.setJoining}
      />
    </div>
  );
}

/**
 * The space's threads: who started each one and what stands beside it. They open nothing, so they
 * are plain text, not links.
 *
 * @returns the heading and the list
 */
function SampleThreads({ threads }: { threads: readonly SampleThread[] }) {
  const { t } = useLandingPageTranslation();
  return (
    <div className="flex min-w-0 flex-col gap-2">
      <h3 className="m-0 type-subheading text-ink-heading">{t('trySpace.threads')}</h3>
      <ul className="m-0 list-none divide-y divide-hairline p-0">
        {threads.map((thread) => (
          <li key={thread.title} className="flex min-w-0 items-center gap-3 py-3">
            <PersonAvatar name={thread.starter} handle={null} size="about" />
            <div className="flex min-w-0 flex-col gap-1">
              <span className="type-label font-semibold wrap-anywhere text-ink-heading">
                {thread.title}
              </span>{' '}
              <span className="type-meta wrap-anywhere text-ink-muted">
                {[t('trySpace.by', { name: thread.starter }), thread.state]
                  .filter((words) => words !== '')
                  .join(' · ')}
              </span>
            </div>
          </li>
        ))}
      </ul>
    </div>
  );
}

/**
 * Renders the choices and the space.
 *
 * @returns the choices, with the space beside them from 1024 px
 */
export default function TrySpaceSample(props: TrySpaceSampleProps) {
  const headingId = useId();
  const { t } = useSpacesTranslation();
  const space = useTriedSpace(props.sampleKey, props.exampleName);
  return (
    <div className="grid items-start gap-8 rounded-card bg-paper p-4 sm:p-8 lg:grid-cols-[minmax(0,1fr)_minmax(0,2fr)] lg:gap-10">
      <SpaceChoices space={space} />
      <section aria-labelledby={headingId} className="flex min-w-0 flex-col items-start gap-3">
        {/* Step 1: the banner and the name. An empty field keeps the heading's height. */}
        <div className="relative aspect-[7/1] w-full overflow-hidden rounded-card border border-hairline">
          <SpaceBannerBand banner={space.banner} pictureUrl={null} />
        </div>
        <h2 id={headingId} className="m-0 type-title wrap-anywhere text-ink-heading">
          {space.name.trim() === '' ? '\u00a0' : space.name}
        </h2>
        {/* Step 2: who reads, who posts and whose it is, then what it is about. */}
        <SpaceFacts
          space={sampleFacts}
          after={[{ text: `${t('space.ownerLine')} ${props.ownerName}` }]}
        />
        <p className="m-0 type-lead text-ink">{props.description}</p>
        {/* Step 3: joining; another way to join starts it again. */}
        <SampleSpaceJoin key={space.joining} joining={space.joining} ownerName={props.ownerName} />
        {/* Step 4: the threads, with the rules beside them where they fit. */}
        <div className="mt-3 grid w-full items-start gap-6 xl:grid-cols-[minmax(0,1fr)_minmax(0,240px)]">
          <SampleThreads threads={props.threads} />
          <SpaceRulesCard space={{ rules: props.rules }} headingLevel={3} />
        </div>
      </section>
    </div>
  );
}

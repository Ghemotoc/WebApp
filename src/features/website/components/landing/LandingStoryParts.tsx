/**
 * LandingStoryParts: "Everything a story needs" (NEWLOOK-3b; redrawn in S1-E11-85, the drawing
 * Robert approved on 23 Dec 2026).
 *
 * Four tabs, Write, Read, Together and Classes. Write is pressed on arrival and one part is always
 * open, its color band across the page: yellow for Write (the editor made small), sky for Read
 * (three covers), pink for Together (a line of a story and the talk about it) and green for
 * Classes (the class points and tools). Each band ends with its own link. Every part's words are
 * in the page from the start, the closed ones hidden, so search engines read them all; a closed
 * part's picture is drawn the first time it opens, so the first visit loads nothing extra. Every
 * word comes from the CMS (storyParts); the block stays away while staff leave it empty. The tabs
 * follow the WAI-ARIA tabs pattern (arrow keys, Home and End move between them).
 * Who shows it: WebsiteHomePage. What it calls: LandingPartPicture and LandingMoreLink.
 */
import { useRef, useState, type KeyboardEvent } from 'react';

import { languageAttributes } from '@/lib/text-direction';
import type { HomeStoryParts } from '@/schemas/websiteContent';

import { storyPartNames, type StoryPartName } from '../../lib/homePageFields';
import { withBrand } from '../../lib/brandText';

import { LandingMoreLink } from './LandingMoreLink';
import { LandingPartPicture } from './LandingPartPicture';

/**
 * Each part's band colour and where its link goes: the part's own landing page (Robert, 13 Dec
 * 2026: phones have no top-bar menu with these pages, so "Explore writing", "Start reading", "See
 * Together" and "For teachers" open /c/write, /c/read, /c/together and /c/teachers).
 */
const partLooks: Record<StoryPartName, { band: string; address: string }> = {
  write: { band: 'bg-card-yellow', address: '/c/write' },
  read: { band: 'bg-card-sky', address: '/c/read' },
  together: { band: 'bg-card-pink', address: '/c/together' },
  classes: { band: 'bg-card-green', address: '/c/teachers' },
};

/**
 * Which tab an arrow key, Home or End moves to.
 *
 * @param key - the key pressed
 * @param current - the selected tab's place
 * @returns the new place, or null for any other key
 */
function nextPlace(key: string, current: number): number | null {
  const count = storyPartNames.length;
  if (key === 'ArrowRight') return (current + 1) % count;
  if (key === 'ArrowLeft') return (current - 1 + count) % count;
  if (key === 'Home') return 0;
  if (key === 'End') return count - 1;
  return null;
}

/**
 * The row of four tabs.
 *
 * @returns the tab list
 */
function PartTabs({
  parts,
  selected,
  onSelect,
}: {
  parts: HomeStoryParts;
  selected: StoryPartName;
  onSelect: (name: StoryPartName) => void;
}) {
  const buttons = useRef<(HTMLButtonElement | null)[]>([]);
  const selectedPlace = storyPartNames.indexOf(selected);
  // Arrow keys, Home and End choose another tab and move the focus onto it.
  const onKeyDown = (event: KeyboardEvent<HTMLButtonElement>) => {
    const place = nextPlace(event.key, selectedPlace);
    const target = place === null ? undefined : storyPartNames[place];
    if (place === null || target === undefined) return;
    event.preventDefault();
    onSelect(target);
    buttons.current[place]?.focus();
  };
  return (
    <div
      role="tablist"
      aria-labelledby="landing-parts-heading"
      className="grid grid-cols-2 gap-2 min-[360px]:grid-cols-4 sm:flex sm:flex-wrap sm:justify-center"
    >
      {storyPartNames.map((name, place) => {
        const isSelected = name === selected;
        return (
          <button
            key={name}
            ref={(element) => {
              buttons.current[place] = element;
            }}
            type="button"
            role="tab"
            id={`landing-part-tab-${name}`}
            aria-selected={isSelected}
            aria-controls={`landing-part-panel-${name}`}
            tabIndex={isSelected ? 0 : -1}
            onClick={() => onSelect(name)}
            onKeyDown={onKeyDown}
            className={`inline-flex min-h-11 items-center justify-center rounded-field border px-1 py-2 type-label sm:px-5 font-semibold ${
              isSelected
                ? 'border-chip-on bg-chip-on text-chip-on-text'
                : 'border-control-border bg-paper text-ink-heading hover:bg-tint'
            }`}
          >
            {withBrand(parts[name].tab)}
          </button>
        );
      })}
    </div>
  );
}

/**
 * One part's band: its words and link, and its picture once the part has been opened.
 *
 * @param props.isOpen - whether its tab is the pressed one
 * @param props.wasOpened - whether the picture may load
 * @returns the tab panel
 */
function PartPanel({
  name,
  parts,
  isOpen,
  wasOpened,
}: {
  name: StoryPartName;
  parts: HomeStoryParts;
  isOpen: boolean;
  wasOpened: boolean;
}) {
  const part = parts[name];
  const look = partLooks[name];
  return (
    <div
      role="tabpanel"
      id={`landing-part-panel-${name}`}
      aria-labelledby={`landing-part-tab-${name}`}
      hidden={!isOpen}
      className={`${isOpen ? 'grid' : 'hidden'} items-center gap-8 rounded-card px-3 py-6 text-on-card min-[360px]:px-5 min-[360px]:py-8 sm:p-10 lg:min-h-[520px] lg:grid-cols-[minmax(0,1fr)_minmax(0,1.2fr)] lg:gap-12 lg:p-14 ${look.band}`}
    >
      <div className="flex min-w-0 flex-col">
        <h3 className="m-0 type-h2 text-balance text-on-card lg:type-title">
          {withBrand(part.heading)}
        </h3>
        <p className="m-0 mt-4 mb-6 max-w-[56ch] type-lead text-on-card">{withBrand(part.body)}</p>
        <LandingMoreLink to={look.address} words={withBrand(part.link)} />
      </div>
      <div className="min-w-0">{wasOpened && <LandingPartPicture name={name} parts={parts} />}</div>
    </div>
  );
}

/**
 * Renders the block.
 *
 * @param props.parts - the block's words from the CMS
 * @param props.language - the copy's language
 * @returns the section
 */
export function LandingStoryParts({
  parts,
  language,
}: {
  parts: HomeStoryParts;
  language: string;
}) {
  const [selected, setSelected] = useState<StoryPartName>('write');
  const [opened, setOpened] = useState<readonly StoryPartName[]>(['write']);
  /** Opens a part and remembers it, so its picture (and what was typed in Write) stays. */
  function open(name: StoryPartName) {
    setSelected(name);
    setOpened((names) => (names.includes(name) ? names : [...names, name]));
  }
  return (
    <section
      aria-labelledby="landing-parts-heading"
      {...languageAttributes(language)}
      className="flex flex-col"
    >
      <div className="mb-8 flex flex-col items-center gap-4 text-center">
        <h2
          id="landing-parts-heading"
          className="m-0 type-h2 text-balance text-ink-heading sm:type-title lg:type-display"
        >
          {withBrand(parts.heading)}
        </h2>
        <p className="m-0 max-w-[56ch] type-lead text-ink">{withBrand(parts.lede)}</p>
      </div>
      <PartTabs parts={parts} selected={selected} onSelect={open} />
      <div className="mt-6">
        {storyPartNames.map((name) => (
          <PartPanel
            key={name}
            name={name}
            parts={parts}
            isOpen={name === selected}
            wasOpened={opened.includes(name)}
          />
        ))}
      </div>
    </section>
  );
}

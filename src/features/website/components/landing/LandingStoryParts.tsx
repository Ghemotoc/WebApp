/**
 * LandingStoryParts: "Everything a story needs, in one place" (NEWLOOK-3b; board A02).
 *
 * Four tabs, Write, Read, Together and Classes. Write is pressed on arrival and one part is always
 * open, its colour band across the page: yellow for Write (the editor made small), sky for Read
 * (three covers from Trending), pink for Together (a reader's note and the writer's answer) and
 * lilac for Classes (a big figure). Each band ends with its own link. Every word comes from the
 * CMS (storyParts); the block stays away while staff leave it empty. The tabs follow the WAI-ARIA
 * tabs pattern (arrow keys, Home and End move between them).
 * Who shows it: WebsiteHomePage. What it calls: LandingWriteSketch, LandingCovers.
 */
import { useRef, useState, type KeyboardEvent, type ReactNode } from 'react';
import { Link } from 'react-router';

import { languageAttributes } from '@/lib/text-direction';
import type { HomeStoryParts } from '@/schemas/websiteContent';

import { storyPartNames, type StoryPartName } from '../../lib/homePageFields';
import { withBrand } from '../../lib/brandText';

import { LandingCovers } from './LandingCovers';
import { LandingWriteSketch } from './LandingWriteSketch';

/**
 * Each part's band colour and where its link goes: the part's own landing page (Robert, 13 Dec
 * 2026: phones have no top-bar menu with these pages, so "Explore writing", "Start reading", "See
 * Together" and "For teachers" open /c/write, /c/read, /c/together and /c/teachers).
 */
const partLooks: Record<StoryPartName, { band: string; address: string }> = {
  write: { band: 'bg-card-yellow', address: '/c/write' },
  read: { band: 'bg-card-sky', address: '/c/read' },
  together: { band: 'bg-card-pink', address: '/c/together' },
  classes: { band: 'bg-tint', address: '/c/teachers' },
};

/**
 * The picture beside a part's words.
 *
 * @param props.name - the part
 * @param props.parts - the block's words
 * @returns the picture
 */
function PartPicture({ name, parts }: { name: StoryPartName; parts: HomeStoryParts }): ReactNode {
  if (name === 'write') return <LandingWriteSketch button={withBrand(parts.write.button)} />;
  if (name === 'read') return <LandingCovers kind="popular" coverClassName="w-28 lg:w-40" />;
  if (name === 'together') {
    return (
      <div className="flex flex-col gap-3">
        <p className="m-0 max-w-[80%] self-start rounded-card bg-paper px-4 py-3 text-ink-heading">
          {withBrand(parts.together.note)}
        </p>
        <p className="m-0 max-w-[80%] self-end rounded-card bg-primary px-4 py-3 text-on-primary">
          {withBrand(parts.together.answer)}
        </p>
      </div>
    );
  }
  return (
    <p className="m-0 flex flex-col items-center text-center text-on-card">
      <span className="font-story type-display-1">{parts.classes.figure}</span>
      <span>{withBrand(parts.classes.figureLabel)}</span>
    </p>
  );
}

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
      className="flex flex-wrap justify-center gap-2"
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
            aria-controls="landing-part-panel"
            tabIndex={isSelected ? 0 : -1}
            onClick={() => onSelect(name)}
            onKeyDown={onKeyDown}
            className={`inline-flex h-11 items-center rounded-field border px-5 type-label font-semibold ${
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
 * The panel's two columns, as the board draws them (kit ag.css .lband and .lband.wide; Robert,
 * 12 Dec 2026: "the writer has more space in the box than the text"). Write gives the editor a
 * fixed 640 px and the words the rest from 1360 px, and below that puts the editor under the
 * words at full width (the board's 1024 px frame); the other parts keep 520 px for their picture.
 */
const panelColumns: Record<StoryPartName, string> = {
  write: 'min-[1360px]:grid-cols-[minmax(0,1fr)_640px]',
  read: 'lg:grid-cols-[minmax(0,1fr)_minmax(0,520px)]',
  together: 'lg:grid-cols-[minmax(0,1fr)_minmax(0,520px)]',
  classes: 'lg:grid-cols-[minmax(0,1fr)_minmax(0,520px)]',
};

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
  const part = parts[selected];
  const look = partLooks[selected];
  return (
    <section
      aria-labelledby="landing-parts-heading"
      {...languageAttributes(language)}
      className="flex flex-col gap-8"
    >
      <div className="flex flex-col items-center gap-3 text-center">
        <h2 id="landing-parts-heading" className="m-0 type-title lg:type-display text-ink-heading">
          {withBrand(parts.heading)}
        </h2>
        <p className="m-0 text-ink-muted">{withBrand(parts.lede)}</p>
      </div>
      <PartTabs parts={parts} selected={selected} onSelect={setSelected} />
      <div
        role="tabpanel"
        id="landing-part-panel"
        aria-labelledby={`landing-part-tab-${selected}`}
        className={`grid items-center gap-8 rounded-card p-6 text-on-card lg:gap-12 lg:p-12 ${panelColumns[selected]} ${look.band}`}
      >
        <div className="flex min-w-0 flex-col gap-4">
          <h3 className="m-0 type-title text-on-card">{withBrand(part.heading)}</h3>
          <p className="m-0 type-long text-on-card">{withBrand(part.body)}</p>
          <Link
            to={look.address}
            className="font-semibold text-on-card underline underline-offset-4"
          >
            {withBrand(part.link)} <span aria-hidden="true">→</span>
          </Link>
        </div>
        <PartPicture name={selected} parts={parts} />
      </div>
    </section>
  );
}

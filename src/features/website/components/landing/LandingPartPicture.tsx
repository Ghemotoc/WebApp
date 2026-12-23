/**
 * LandingPartPicture: what sits beside a part's words in "Everything a story needs" (S1-E11-85;
 * the drawing Robert approved on 23 Dec 2026): the small editor for Write, three covers for Read,
 * a line of a story with a reader's note and the writer's answer for Together, and the class
 * points with the three class tools for Classes. LandingStay draws the same note and answer, and
 * the same figure.
 * Who uses it: LandingStoryParts; LandingStay uses TalkBubbles. What it calls: LandingWriteSketch
 * and LandingCovers.
 */
import type { ReactNode } from 'react';

import { ActionIcon, type ActionIconName } from '@/components/icons/ActionIcon';
import { cn } from '@/lib/utils';
import type { HomeStoryParts } from '@/schemas/websiteContent';

import { withBrand } from '../../lib/brandText';
import type { StoryPartName } from '../../lib/homePageFields';

import { LandingCovers } from './LandingCovers';
import { LandingWriteSketch } from './LandingWriteSketch';

/** One icon per class tool, in the order the CMS lists them: tasks, competitions, certificates. */
const pointIcons: readonly ActionIconName[] = ['clipboard', 'trophy', 'award'];

/**
 * A reader's note on the left and the writer's answer on the right, as speech bubbles.
 *
 * @param props.note - the reader's words
 * @param props.answer - the writer's words
 * @param props.noteClassName - the note's fill, which differs by the card it sits on
 * @returns the two bubbles
 */
export function TalkBubbles({
  note,
  answer,
  noteClassName,
}: {
  note: string;
  answer: string;
  noteClassName: string;
}) {
  return (
    <>
      <p
        className={cn(
          'm-0 w-fit max-w-[80%] self-start rounded-card rounded-bl-tail px-5 py-3 text-left text-ink-heading',
          noteClassName,
        )}
      >
        {withBrand(note)}
      </p>
      <p className="m-0 w-fit max-w-[80%] self-end rounded-card rounded-br-tail bg-chip-on px-5 py-3 text-left text-chip-on-text">
        {withBrand(answer)}
      </p>
    </>
  );
}

/**
 * A line of a story, one sentence of it marked, with the talk about it underneath.
 *
 * @returns the box
 */
function TogetherPicture({ part }: { part: HomeStoryParts['together'] }) {
  return (
    <div className="flex flex-col gap-4 rounded-card bg-story-paper px-5 py-6 sm:p-10">
      {part.line.trim() !== '' && (
        <p className="m-0 mb-2 font-story type-reading text-ink-heading">
          <mark className="landing-mark rounded-tail px-1">{withBrand(part.line)}</mark>{' '}
          {withBrand(part.lineRest)}
        </p>
      )}
      <TalkBubbles note={part.note} answer={part.answer} noteClassName="bg-card-sky" />
    </div>
  );
}

/**
 * The class points figure beside the class tools.
 *
 * @returns the box
 */
function ClassesPicture({ part }: { part: HomeStoryParts['classes'] }) {
  const points = part.points.filter((point) => point.trim() !== '');
  return (
    <div className="grid items-center gap-3 rounded-card bg-paper px-5 py-6 text-ink sm:grid-cols-2 sm:gap-8 sm:p-10">
      <p className="m-0 flex flex-col">
        <span className="font-story type-display-hero-m font-semibold text-ink-heading">
          {part.figure}
        </span>
        <span>{withBrand(part.figureLabel)}</span>
      </p>
      {points.length > 0 && (
        <ul className="m-0 flex list-none flex-col divide-y divide-hairline p-0">
          {points.map((point, place) => (
            <li key={point} className="flex items-center gap-3 py-4 font-semibold text-ink-heading">
              <ActionIcon name={pointIcons[place] ?? 'award'} size={24} className="shrink-0" />
              {withBrand(point)}
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

/**
 * Renders the picture of one part.
 *
 * @param props.name - the part
 * @param props.parts - the block's words from the CMS
 * @returns the picture
 */
export function LandingPartPicture({
  name,
  parts,
}: {
  name: StoryPartName;
  parts: HomeStoryParts;
}): ReactNode {
  if (name === 'write') return <LandingWriteSketch button={withBrand(parts.write.button)} />;
  if (name === 'read') return <LandingCovers kind="popular" />;
  if (name === 'together') return <TogetherPicture part={parts.together} />;
  return <ClassesPicture part={parts.classes} />;
}

/**
 * Guards the website's icons (S1-E16-63; Robert, 1 Jan 2027: Phosphor on the website and Android):
 * every drawing is Phosphor's own, every icon has the weight it is shown in, and a hand-drawn icon
 * can't come back by accident.
 * What it reads: the icon list, Phosphor's files beside it and every component under src/.
 */
import { globSync, readdirSync, readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';

import { phosphorFolder } from '../contracts/phosphor-icons';
import { buildDrawingFiles } from './phosphor-drawings';
import { phosphorFileName, readIconSets } from './phosphor-sets';

const root = process.cwd();
const sets = readIconSets(root);

/** Each icon component that takes a name: its set and the size it has when none is written. */
const namedComponents: Readonly<Record<string, { set: string; defaultSize: number }>> = {
  NavIcon: { set: 'nav', defaultSize: 22 },
  ActionIcon: { set: 'action', defaultSize: 16 },
  StoryIcon: { set: 'story', defaultSize: 18 },
  StaffMenuIcon: { set: 'staff', defaultSize: 22 },
};

/**
 * The components that may hold an <svg> of their own, and why. An icon never joins this list only
 * because it is quicker to draw: it joins when Phosphor has nothing that means the same and DESIGN
 * says yes.
 */
const ownDrawings: Readonly<Record<string, string>> = {
  'src/components/icons/PhosphorIcon.tsx': "the frame around Phosphor's drawings",
  'src/components/icons/AboutIcon.tsx': 'the crossed-out robot of "No AI"',
  'src/features/comments/components/ReactionIcon.tsx': 'the surprised face',
  'src/features/writing/components/EditorToolbarIcons.tsx': 'the stanza break',
  'src/components/covers/DrawnCover.tsx': 'a drawn cover',
  'src/features/atlas/components/CastLines.tsx': 'the lines of the relationship map',
  'src/features/atlas/components/FamilyTreeLines.tsx': 'the lines of the family tree',
  'src/features/atlas/components/LineSample.tsx': "a line of the map's key",
  'src/features/atlas/components/StoryQrCard.tsx': 'a QR code',
  'src/features/certificates/components/CertificateFrame.tsx': "a certificate's frame",
  'src/features/library/components/ReadingGoalRing.tsx': 'the ring of the reading goal',
  'src/features/spaces/components/ClassInviteQrCode.tsx': 'a QR code',
  'src/features/spaces/components/SpaceShareDialog.tsx': 'a QR code',
  'src/features/staff/components/metrics/GrowthPlot.tsx': 'a chart',
  'src/features/story-stats/components/StatsReadThrough.tsx': 'a chart',
  'src/features/writing/components/FollowersLinePlot.tsx': 'a chart',
};

/** Dots are bold at every size, because thin ones can't be seen (DESIGN, 1 Jan 2027). */
const boldAtEverySize: readonly string[] = ['more', 'grip'];

/** Every component of the website, without its tests. */
const components = globSync('src/**/*.tsx').filter((file) => !file.includes('.test.'));

/**
 * Finds the icons of one component that are written with a plain name and size, such as
 * `<ActionIcon name="plus" size={16} />`. TypeScript already checks that the name exists.
 *
 * @returns the component, the icon, the weight its size needs and whether it is shown filled.
 */
function writtenIcons(source: string) {
  return [...source.matchAll(/<(\w+Icon)\b([^<>]*?)\/>/g)].flatMap(
    ([, component = '', props = '']) => {
      const known = namedComponents[component];
      const icon = /\bname="(\w+)"/.exec(props)?.[1];
      const sizes = /\bsize=\{([^}]+)\}/
        .exec(props)?.[1]
        ?.match(/\b\d+\b/g)
        ?.map(Number);
      if (!known || !icon) return [];
      return (sizes ?? [known.defaultSize]).map((size) => ({
        set: known.set,
        icon,
        weight: size < 20 || boldAtEverySize.includes(icon) ? 'bold' : 'regular',
        isFilled: /\bisFilled\b/.test(props),
      }));
    },
  );
}

describe("the website's icons", () => {
  it("are Phosphor's own drawings (after a change, run npm run icons:draw)", async () => {
    for (const [path, contents] of await buildDrawingFiles(root)) {
      expect(readFileSync(path, 'utf8') === contents, path).toBe(true);
    }
  });

  it('have the bold drawing under 20 px, the line drawing from 20 px and the filled one when on', () => {
    // An entry here means: add that weight to the icon in icon-sets.json, then npm run icons:draw.
    const missing = components.flatMap((file) =>
      writtenIcons(readFileSync(file, 'utf8')).flatMap(({ set, icon, weight, isFilled }) => {
        const weights: readonly string[] = sets[set]?.icons[icon]?.slice(1) ?? [];
        const needed = isFilled ? [weight, 'fill'] : [weight];
        return needed
          .filter((each) => !weights.includes(each))
          .map((each) => `${file}: ${set} ${icon} ${each}`);
      }),
    );
    expect(missing).toEqual([]);
  });

  it('are never drawn by hand inside a component', () => {
    // A new file here: use one of the components in src/components/icons/ instead of an <svg>.
    const drawnByHand = components.filter((file) => readFileSync(file, 'utf8').includes('<svg'));
    expect(drawnByHand.toSorted()).toEqual(Object.keys(ownDrawings).toSorted());
  });

  it("keep no Phosphor file that nothing uses, and never a staff icon in the apps' sets", () => {
    const appOnly = readFileSync('src/components/icons/appOnlyIcons.tsx', 'utf8');
    const used = new Set(
      [...appOnly.matchAll(/\/\/ Phosphor: ([a-z0-9-]+)/g)].map(([, name]) => name),
    );
    for (const set of Object.values(sets)) {
      for (const [name, ...weights] of Object.values(set.icons)) {
        // The apps take the line drawing too, so its file stays even if the website never shows it.
        if (set.forApps) used.add(name);
        for (const weight of weights) used.add(phosphorFileName(name, weight));
      }
    }
    const files = readdirSync(phosphorFolder).filter((file) => file.endsWith('.svg'));
    expect(files.filter((file) => !used.has(file.replace('.svg', '')))).toEqual([]);
    expect(sets['staff']?.forApps).toBe(false);
  });
});

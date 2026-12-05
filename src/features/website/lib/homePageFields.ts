/**
 * The home page editor's fields, in the landing's order (story S1-E11-06 criteria 3 and 5; the
 * landing in the new look, NEWLOOK-3b, board A02).
 *
 * Who calls it: HomePageEditor. The paths are the database's field names
 * (cms_home_page_problems()), so a field the server refuses is named the same way here. The
 * parts the new landing no longer draws (the short points, "Why write here", the safety lines,
 * the "Your rights" card and the LOOK-3 bands) are no longer fields: a stored version keeps them,
 * and nothing shows them.
 */
import {
  homePageLimits,
  type HomePageContent,
  type HomeSteps,
  type HomeStay,
  type HomeStoryParts,
} from '@/schemas/websiteContent';

/** One field: its path, its limit and whether it is a few lines long. */
export interface HomePageField {
  path: string;
  limit: number;
  isMultiline: boolean;
}

/**
 * A field.
 *
 * @returns the field
 */
function field(path: string, limit: number, isMultiline = false): HomePageField {
  return { path, limit, isMultiline };
}

/** The hero's fields: the title, its line, the two buttons, the note under them and the facts. */
export const heroFields: HomePageField[] = [
  field('eyebrow', homePageLimits.eyebrow),
  field('headlineFirst', homePageLimits.headline),
  field('headlineSecond', homePageLimits.headline),
  field('lede', homePageLimits.lede, true),
  field('primaryButton', homePageLimits.button),
  field('secondaryButton', homePageLimits.button),
  field('heroNote', homePageLimits.heroNote, true),
  field('factsLine', homePageLimits.factsLine, true),
];

/** The four parts behind the tabs of "Everything a story needs", in the tabs' order. */
export const storyPartNames = ['write', 'read', 'together', 'classes'] as const;
export type StoryPartName = (typeof storyPartNames)[number];

/**
 * One part's fields: its tab, heading, text and link, plus the extras its picture needs.
 *
 * @param name - the part
 * @returns the fields
 */
function partFieldsOf(name: StoryPartName): HomePageField[] {
  const prefix = `storyParts.${name}`;
  const fields = [
    field(`${prefix}.tab`, homePageLimits.partTab),
    field(`${prefix}.heading`, homePageLimits.partHeading),
    field(`${prefix}.body`, homePageLimits.partBody, true),
    field(`${prefix}.link`, homePageLimits.partLink),
  ];
  if (name === 'write') return [...fields, field(`${prefix}.button`, homePageLimits.partLink)];
  if (name === 'together') {
    return [
      ...fields,
      field(`${prefix}.note`, homePageLimits.partNote),
      field(`${prefix}.answer`, homePageLimits.partNote),
    ];
  }
  if (name === 'classes') {
    return [
      ...fields,
      field(`${prefix}.figure`, homePageLimits.partFigure),
      field(`${prefix}.figureLabel`, homePageLimits.partFigureLabel),
    ];
  }
  return fields;
}

/** "Everything a story needs": its heading and line, then each part. Leave it empty to hide it. */
export const storyPartFields: HomePageField[] = [
  field('storyParts.heading', homePageLimits.sectionHeading),
  field('storyParts.lede', homePageLimits.partsLede, true),
  ...storyPartNames.flatMap((name) => partFieldsOf(name)),
];

/** "Start in 3 steps" and "Why readers and writers stay", then the questions heading. */
export const lowerFields: HomePageField[] = [
  field('steps.heading', homePageLimits.sectionHeading),
  ...[0, 1, 2].flatMap((index) => [
    field(`steps.items.${String(index)}.title`, homePageLimits.stepTitle),
    field(`steps.items.${String(index)}.body`, homePageLimits.stepBody, true),
  ]),
  field('steps.button', homePageLimits.partLink),
  field('stay.heading', homePageLimits.sectionHeading),
  ...[0, 1, 2].flatMap((index) => [
    field(`stay.cards.${String(index)}.title`, homePageLimits.stayTitle),
    field(`stay.cards.${String(index)}.body`, homePageLimits.stayBody, true),
    field(`stay.cards.${String(index)}.link`, homePageLimits.stayLink),
  ]),
  field('stay.note', homePageLimits.partNote),
  field('stay.answer', homePageLimits.partNote),
  field('questionsHeading', homePageLimits.sectionHeading),
];

/**
 * An empty "Everything a story needs", so the editor's fields have somewhere to write.
 *
 * @returns the block with every field empty
 */
export function emptyStoryParts(): HomeStoryParts {
  const part = () => ({ tab: '', heading: '', body: '', link: '' });
  return {
    heading: '',
    lede: '',
    write: { ...part(), button: '' },
    read: part(),
    together: { ...part(), note: '', answer: '' },
    classes: { ...part(), figure: '', figureLabel: '' },
  };
}

/**
 * An empty "Start in 3 steps".
 *
 * @returns the block with every field empty
 */
export function emptySteps(): HomeSteps {
  return { heading: '', items: [0, 1, 2].map(() => ({ title: '', body: '' })), button: '' };
}

/**
 * An empty "Why readers and writers stay".
 *
 * @returns the block with every field empty
 */
export function emptyStay(): HomeStay {
  return {
    heading: '',
    cards: [0, 1, 2].map(() => ({ title: '', body: '', link: '' })),
    note: '',
    answer: '',
  };
}

/**
 * A home page with every optional block present, so the editor can write into each (versions
 * saved before the new look lack them).
 *
 * @param page - the page as saved
 * @returns the page with empty blocks added where they were missing
 */
export function withEveryPart(page: HomePageContent): HomePageContent {
  return {
    ...page,
    storyParts: page.storyParts ?? emptyStoryParts(),
    steps: page.steps ?? emptySteps(),
    stay: page.stay ?? emptyStay(),
  };
}

/**
 * An empty home page, for a language with no version yet.
 *
 * @returns the content with every field empty
 */
export function emptyHomePage(): HomePageContent {
  return {
    eyebrow: '',
    headlineFirst: '',
    headlineSecond: '',
    lede: '',
    primaryButton: '',
    secondaryButton: '',
    heroNote: '',
    factsLine: '',
    questionsHeading: '',
    storyParts: emptyStoryParts(),
    steps: emptySteps(),
    stay: emptyStay(),
  };
}

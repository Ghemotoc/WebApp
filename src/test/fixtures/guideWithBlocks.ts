/**
 * A writing guide that holds every visual block, a challenge with every part, a book with its heading
 * and quote, and a picture at the top (story S1-E11-126). The words are made up for the tests.
 *
 * Who uses it: the unit tests of the guide page and its blocks, server/guide-words.test.ts, and
 * e2e/guide-blocks.spec.ts, which publishes it in the test database.
 */

/** A picture in public/guide-pictures/, with its real size. */
const mapPicture = { file: 'treasure-island-map.webp', width: 1200, height: 1889 };

/** Two scenes with an answer each: plain cards of paper, side by side. */
export const scenesWithAnswers = {
  type: 'scenes',
  afterParagraph: 1,
  question: 'Which line belongs to Mara?',
  cards: [
    {
      title: 'Draft one',
      scene: 'Mara shut the gate.\n\n"Later," she said, and she meant never.',
      source: '*The Long Field*, chapter 2',
      marks: [{ phrase: 'she meant never', note: 'She hides what she thinks.' }],
    },
    {
      title: 'Draft two',
      scene: 'Mara left the gate open and told everybody why.',
      marks: [{ phrase: 'told everybody why', note: 'Mara never explains herself.' }],
    },
  ],
};

/** Two cards that explain something around their scene. */
export const scenesWithSlip = {
  type: 'scenes',
  cards: [
    {
      title: 'The slip',
      crossedOutLine: 'Her brown eyes closed.',
      scene: 'Her gray eyes closed.',
      timePoints: [
        { title: 'Chapter 1', line: 'Her eyes are gray.' },
        { title: 'Chapter 9', line: 'They must still be gray.', standsOut: true },
      ],
    },
    { title: 'The repair', lineBefore: 'Look it up first.', scene: 'Her gray eyes opened.' },
  ],
};

/** One scene with two marks. */
export const markedScene = {
  type: 'markedScene',
  afterParagraph: 0,
  scene: 'The kettle sang. Jonas did not move, and the letter stayed where it was.',
  marks: [
    { phrase: 'The kettle sang.', note: 'A sound starts the scene.' },
    { phrase: 'stayed where it was', note: 'The letter is still unread.' },
  ],
};

/** A card with two rows. */
export const filledCard = {
  type: 'filledCard',
  name: 'Jonas Reed',
  line: 'Ferryman, forty-one',
  rows: [
    { label: 'Wants', text: 'To sell the ferry.', chapter: '3' },
    { label: 'Never does', text: '- asks for help\n- arrives late' },
  ],
};

/** Three short points, so the line lies flat on a wide screen. */
export const lineInTime = {
  type: 'lineInTime',
  afterParagraph: 1,
  timePoints: [
    { line: 'The ferry leaves.' },
    { title: 'Here', line: 'The storm starts.', standsOut: true },
    { line: 'Nobody is on the other side.' },
  ],
};

/** Two questions to tick. */
export const checklist = {
  type: 'checklist',
  questions: ['Does Mara still hate boats?', 'Is the letter still unread?'],
};

/** The map with two marks. */
export const pictureWithMarks = {
  type: 'pictureWithMarks',
  afterParagraph: 1,
  picture: mapPicture,
  altText: 'A hand-drawn map of an island.',
  caption: 'The map from *Treasure Island*.',
  marks: [
    { x: 30, y: 20, title: 'The hill', note: 'Somebody has to climb it.', source: 'Chapter 13' },
    { x: 60, y: 70, title: 'The bay', note: 'The ship waits here.' },
  ],
};

/** The guide. */
export const guideWithBlocks = {
  title: 'How to test a guide',
  summary: 'A guide with every block in it.',
  area: 'start',
  level: 'first_steps',
  author: 'robert',
  order: 99,
  minutes: 6,
  intro: 'Every block stands in this guide once.',
  picture: mapPicture,
  pictureAlt: 'The map at the top.',
  pictureCaption: 'A map for the **start**.',
  steps: [
    {
      heading: 'Compare two drafts',
      body: 'Read both drafts.\n\nThen pick one.',
      blocks: [scenesWithAnswers, scenesWithSlip],
    },
    { heading: 'Mark a scene', body: 'Look at the marks.', blocks: [markedScene] },
    { heading: 'Keep a card', body: 'One card each.', blocks: [filledCard, checklist] },
    {
      heading: 'Draw the time',
      body: 'Put it in order.\n\n1. First this.\n\n2. Then that.',
      blocks: [lineInTime, pictureWithMarks],
    },
  ],
  example: {
    title: 'The Long Field',
    author: 'A. Tester',
    heading: 'Read how Mara stays silent',
    quote: '"Later," she said.',
    text: 'Count how often she answers.',
    link: '',
  },
  tryIt: {
    title: 'The unread letter',
    minutes: 10,
    text: 'Write the scene in which the letter is opened.',
    limit: 'Two hundred words, no names',
    rules: ['Nobody says what the letter holds.', 'Start with a sound.'],
    timePoints: [
      { line: 'The letter arrives.' },
      { title: 'Your scene', line: 'It is opened.', standsOut: true },
    ],
    question: 'Can a reader tell who wrote the letter?',
    sample: 'The seal cracked. Jonas read one line and sat down.',
    explanation: 'He sits down, so we know it is bad.',
  },
};

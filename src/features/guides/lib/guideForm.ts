/**
 * The staff Guides editor's form values: an empty guide, area or author, the form made from a
 * stored version, what is saved, and each field's id and label (story GUIDES-4).
 *
 * Who calls it: the forms in components/staff/. What it calls: the guide schemas, so the form
 * holds the same shape the database checks (cms_guide_kind_problems()), and guideParts.ts for the parts
 * nobody filled in.
 */
import type { TFunction } from 'i18next';

import type { Json } from '@/lib/database.types';
import type { GuideBlock } from '@/schemas/guideBlocks';
import {
  guideAreaContentSchema,
  guideAuthorContentSchema,
  guideContentSchema,
  type GuideAreaContent,
  type GuideAuthorContent,
  type GuideContent,
  type GuideExample,
  type GuideStep,
} from '@/schemas/guides';

import { withoutEmptyFields } from './guideParts';

/** A new guide: one empty step, a five-minute read and a ten-minute exercise. */
export function emptyGuide(): GuideContent {
  return {
    title: '',
    summary: '',
    subtitle: '',
    area: '',
    level: 'first_steps',
    order: 1,
    minutes: 5,
    intro: '',
    steps: [{ heading: '', body: '' }],
    example: { title: '', author: '', text: '', link: '' },
    tryIt: { title: '', text: '', minutes: 10 },
    related: [],
    author: '',
    picks: [],
    reviewBy: '',
  };
}

/**
 * The form for a guide: the stored content when it fits, laid over an empty guide so every
 * field has a value.
 *
 * @param content - the newest stored content, or undefined for a new guide
 * @returns the form values
 */
export function guideFormOf(content: unknown): GuideContent {
  const parsed = guideContentSchema.partial().safeParse(content ?? {});
  const empty = emptyGuide();
  if (!parsed.success) return empty;
  const stored = Object.fromEntries(
    Object.entries(parsed.data).filter(([, value]) => value !== undefined),
  );
  return { ...empty, ...stored, example: parsed.data.example ?? empty.example };
}

/**
 * A step as it is saved: without the field `blocks` when it has none, and each block without the
 * fields nobody filled in.
 *
 * @returns the step
 */
function stepToSave({ heading, body, blocks = [] }: GuideStep): GuideStep {
  if (blocks.length === 0) return { heading, body };
  return { heading, body, blocks: withoutEmptyFields(blocks) as GuideBlock[] };
}

/**
 * The example as it is saved, or undefined when only its link (or nothing) was filled in: the
 * example is optional, and the database checks one only when it is there.
 *
 * @returns the example
 */
function exampleToSave(example: GuideExample | undefined): GuideExample | undefined {
  const { link = '', ...parts } = example ?? {};
  const filled = withoutEmptyFields(parts) as Partial<GuideExample> | undefined;
  return filled === undefined ? undefined : { title: '', author: '', text: '', ...filled, link };
}

/**
 * The guide as it is saved, without the optional parts nobody filled in (S1-E11-125). The needed
 * texts stay, empty or not, so the draft opens again as it was.
 *
 * @param guide - the form values
 * @returns the content to save
 */
export function guideContentToSave(guide: GuideContent): Json {
  const { example, picture, pictureAlt, pictureCaption, steps, tryIt, ...rest } = guide;
  const topPicture = withoutEmptyFields({ picture, pictureAlt, pictureCaption });
  const savedExample = exampleToSave(example);
  return {
    ...rest,
    steps: steps.map(stepToSave),
    tryIt: { title: '', text: '', ...(withoutEmptyFields(tryIt) as object) },
    ...(savedExample === undefined ? {} : { example: savedExample }),
    ...(topPicture as object | undefined),
  } as unknown as Json;
}

/**
 * The form for an area (or the Guides home's words).
 *
 * @param content - the stored content, or undefined
 * @returns the form values
 */
export function guideAreaFormOf(content: unknown): GuideAreaContent {
  const parsed = guideAreaContentSchema.safeParse(content);
  return parsed.success ? parsed.data : { title: '', summary: '', order: 1 };
}

/**
 * The form for an author.
 *
 * @param content - the stored content, or undefined
 * @returns the form values
 */
export function guideAuthorFormOf(content: unknown): GuideAuthorContent {
  const parsed = guideAuthorContentSchema.safeParse(content);
  return parsed.success ? parsed.data : { name: '', role: '', bio: '' };
}

/**
 * The id of the field for a path the database names, so a refused publish can move the focus to
 * the first field to fix ("steps.2.heading" is "guide-field-steps-2-heading").
 *
 * @param path - the database's field name
 * @returns the element id
 */
export function guideFieldIdOf(path: string): string {
  return `guide-field-${path.replaceAll('.', '-')}`;
}

/**
 * The label of a field the database names, for the list of fields to fix.
 *
 * @param t - the guidesAdmin translation
 * @param path - the database's field name ("title", "steps.2.body", "steps.2.blocks.1.cards.2.scene")
 * @returns the field's label; a part of a block says where it stands ("Step 2, block 1, card 2: Scene")
 */
export function guideFieldLabelOf(t: TFunction, path: string): string {
  const stepMatch = /^steps\.(\d+)\.(heading|body)$/.exec(path);
  if (stepMatch !== null) {
    const key = stepMatch[2] === 'heading' ? 'fields.stepHeading' : 'fields.stepBody';
    return t(key, { number: Number(stepMatch[1]) });
  }
  return t(`fields.${path}`, { defaultValue: '' }) || guidePartLabelOf(t, path);
}

/**
 * The label of a part inside a block, the challenge or the example: where it stands, then its name.
 *
 * @returns for example "Step 2, block 1, card 2: Scene"
 */
function guidePartLabelOf(t: TFunction, path: string): string {
  const names = path.split('.');
  const places: string[] = [];
  // Step 1: each name with a number after it is a place ("cards.2" is "card 2").
  while (names.length > 1) {
    const name = names.shift() ?? '';
    const hasNumber = /^\d+$/.test(names[0] ?? '');
    const number = hasNumber ? Number(names.shift()) : undefined;
    places.push(t(`places.${name}`, { number, defaultValue: name }));
  }
  // Step 2: what is left is the field itself; a plain text in a list has none.
  const where = places.join(', ');
  const [fieldName] = names;
  if (fieldName === undefined) return where;
  const field = t(`parts.${fieldName}`, { defaultValue: fieldName });
  return where === '' ? field : `${where}: ${field}`;
}

/**
 * The phrase at a path such as "steps.2.blocks.1.marks.3.phrase", so the list of fields to fix names
 * the phrase that isn't in its scene.
 *
 * @param guide - the form values
 * @param path - the database's field name
 * @returns the phrase, or empty text for any other field
 */
export function phraseAt(guide: GuideContent, path: string): string {
  if (!path.endsWith('.phrase')) return '';
  const found = path.split('.').reduce<unknown>((part, name) => {
    // The database counts from 1, a list in the form from 0.
    const key = /^\d+$/.test(name) ? Number(name) - 1 : name;
    return (part as Record<string, unknown> | undefined)?.[key];
  }, guide);
  return typeof found === 'string' ? found : '';
}

/**
 * The staff Guides editor's form values: an empty guide, area or author, the form made from a
 * stored version, what is saved, and each field's id and label (story GUIDES-4).
 *
 * Who calls it: the forms in components/staff/. What it calls: the guide schemas, so the form
 * holds the same shape the database checks (cms_guide_kind_problems()).
 */
import type { TFunction } from 'i18next';

import type { Json } from '@/lib/database.types';
import {
  guideAreaContentSchema,
  guideAuthorContentSchema,
  guideContentSchema,
  type GuideAreaContent,
  type GuideAuthorContent,
  type GuideContent,
} from '@/schemas/guides';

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
 * The guide as it is saved: an example with nothing in it is left out, because the example is
 * optional and the database checks one only when it is there.
 *
 * @param guide - the form values
 * @returns the content to save
 */
export function guideContentToSave(guide: GuideContent): Json {
  const { example, ...rest } = guide;
  const hasExample =
    example !== undefined &&
    [example.title, example.author, example.text].some((part) => part !== '');
  return (hasExample ? { ...rest, example } : rest) as unknown as Json;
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
 * @param path - the database's field name ("title", "steps.2.body", "tryIt.minutes")
 * @returns the field's label
 */
export function guideFieldLabelOf(t: TFunction, path: string): string {
  const stepMatch = /^steps\.(\d+)\.(heading|body)$/.exec(path);
  if (stepMatch !== null) {
    const key = stepMatch[2] === 'heading' ? 'fields.stepHeading' : 'fields.stepBody';
    return t(key, { number: Number(stepMatch[1]) });
  }
  return t(`fields.${path}`, { defaultValue: path });
}

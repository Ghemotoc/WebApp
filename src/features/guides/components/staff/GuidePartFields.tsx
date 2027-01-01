/**
 * GuidePartFields: the fields of one part of a guide: a visual block, a card in it, a mark, a point in
 * time, or the extra parts of the exercise, the example and the top picture (story S1-E11-125).
 *
 * It draws what lib/guideParts.ts lists, so the six blocks share one set of fields. A text has no word
 * limit and no counter. In a translation the settings are locked, because they are copied from the
 * English guide, and a field that English leaves out is not drawn.
 * Who shows it: GuideBlocksFields, GuideExtrasFields, GuidePictureFields and, for each item of a list,
 * GuidePartList. What it calls: CountedField, GuideSettingField, GuidePictureField and GuidePartList.
 */
import { useTranslation } from 'react-i18next';

import { CountedField } from '@/features/website/components/staff/CountedField';
import { languageAttributes } from '@/lib/text-direction';

import { guideFieldIdOf } from '../../lib/guideForm';
import { phraseProblemOf, type GuidePart, type GuidePartValue } from '../../lib/guideParts';

import { GuidePartList } from './GuidePartList';
import { GuidePictureField } from './GuidePictureField';
import { GuideSettingField } from './GuideSettingField';

/** What every part of a guide needs to draw its fields. */
export interface GuidePartContext {
  language: string;
  /** True in a translation that follows an English guide. */
  isLocked: boolean;
  /** The problem the database named for a field, or null. */
  problemOf: (path: string) => string | null;
}

/** What the fields need. */
export interface GuidePartFieldsProps extends GuidePartContext {
  parts: GuidePart[];
  value: GuidePartValue;
  /** Where the part stands, as the database names it ("steps.2.blocks.1"); empty for the guide. */
  path: string;
  /** The scene the marks of this part point at, when they do. */
  scene?: string;
  onChange: (next: GuidePartValue) => void;
}

/** What one field needs. */
interface OnePartProps extends Omit<GuidePartFieldsProps, 'parts'> {
  part: GuidePart;
}

/**
 * One text. A phrase to mark says at once when it isn't in its scene.
 *
 * @returns the field
 */
function WordsField({ part, value, path, scene, language, problemOf, onChange }: OnePartProps) {
  const { t } = useTranslation('guidesAdmin');
  const words = typeof value[part.name] === 'string' ? (value[part.name] as string) : '';
  const isPhrase = part.name === 'phrase' && scene !== undefined && words !== '';
  return (
    <CountedField
      id={guideFieldIdOf(path)}
      label={t(`parts.${part.name}`)}
      hint={t(`partHints.${part.name}`, { defaultValue: '' }) || undefined}
      value={words}
      isMultiline={part.kind === 'words' && part.isLong === true}
      rows={3}
      {...languageAttributes(language)}
      serverProblem={isPhrase ? phraseProblemOf(scene, words) : problemOf(path)}
      onChange={(next) => onChange({ ...value, [part.name]: next })}
    />
  );
}

/**
 * One field of any kind.
 *
 * @returns the field
 */
function OnePart(props: OnePartProps) {
  const { part, value, onChange } = props;
  const change = (next: unknown) => onChange({ ...value, [part.name]: next });
  switch (part.kind) {
    case 'words':
      return <WordsField {...props} />;
    case 'picture':
      return <GuidePictureField {...props} value={value[part.name]} onChange={change} />;
    case 'setting':
      return (
        <GuideSettingField {...props} part={part} value={value[part.name]} onChange={change} />
      );
    case 'texts':
    case 'items':
      return <GuidePartList {...props} part={part} value={value[part.name]} onChange={change} />;
  }
}

/**
 * Renders the fields.
 *
 * @returns the fields, one under the other
 */
export function GuidePartFields({ parts, path, scene, ...props }: GuidePartFieldsProps) {
  const { value, isLocked } = props;
  // The marks of a card point at the card's own scene.
  const ownScene = typeof value.scene === 'string' ? value.scene : scene;
  const hasScene = parts.some((part) => part.name === 'scene');
  // In a translation only the fields English uses are drawn.
  const shownParts = parts.filter((part) => !isLocked || value[part.name] != null);
  return (
    <>
      {shownParts.map((part) => (
        <OnePart
          key={part.name}
          {...props}
          part={part}
          path={path === '' ? part.name : `${path}.${part.name}`}
          scene={hasScene ? (ownScene ?? '') : scene}
        />
      ))}
    </>
  );
}

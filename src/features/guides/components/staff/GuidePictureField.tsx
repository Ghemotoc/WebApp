/**
 * GuidePictureField: which picture a guide shows: its file name, width and height (story S1-E11-125).
 *
 * The files lie in public/guide-pictures/ and arrive with a release, so there is nothing to upload here. In a
 * translation the fields are locked: every language shows the same picture.
 * Who shows it: GuidePartFields. What it calls: the shared TextInput.
 */
import { useTranslation } from 'react-i18next';

import { FieldProblem } from '@/components/ui/FieldProblem';
import { TextInput } from '@/components/ui/TextInput';

import { guideFieldIdOf } from '../../lib/guideForm';
import { isPartValue } from '../../lib/guideParts';

/** What the field needs. */
interface GuidePictureFieldProps {
  value: unknown;
  /** The field as the database names it ("steps.1.blocks.2.picture"). */
  path: string;
  isLocked: boolean;
  problemOf: (path: string) => string | null;
  onChange: (next: unknown) => void;
}

/** The three fields of a picture. */
const pictureFields = ['file', 'width', 'height'] as const;

/**
 * Renders the picture's fields.
 *
 * @returns the group
 */
export function GuidePictureField(props: GuidePictureFieldProps) {
  const { value, path, isLocked, problemOf, onChange } = props;
  const { t } = useTranslation('guidesAdmin');
  const { t: tWebsite } = useTranslation('websiteAdmin');
  const picture = isPartValue(value) ? value : {};
  const problemText = (problem: string | null) =>
    problem === null
      ? undefined
      : tWebsite(`problems.${problem}`, { defaultValue: tWebsite('problems.invalid') });
  /** Keeps a size as a number and the file name as it is typed. */
  const change = (name: (typeof pictureFields)[number], typed: string) => {
    const size = typed === '' ? undefined : Number(typed);
    onChange({ ...picture, [name]: name === 'file' ? typed : size });
  };
  const wholeProblem = problemText(problemOf(path));
  return (
    // tabIndex -1: a refused publish moves the focus here when the whole picture is missing.
    <fieldset
      id={guideFieldIdOf(path)}
      tabIndex={-1}
      aria-describedby={wholeProblem === undefined ? undefined : `${guideFieldIdOf(path)}-error`}
      className="m-0 flex flex-col gap-2 border-0 p-0"
    >
      <legend className="mb-1 type-body font-semibold text-ink">{t('parts.picture')}</legend>
      <div className="grid gap-4 md:grid-cols-3">
        {pictureFields.map((name) => (
          <TextInput
            key={name}
            id={guideFieldIdOf(`${path}.${name}`)}
            type={name === 'file' ? 'text' : 'number'}
            label={t(`parts.${name}`)}
            hint={name === 'file' ? t('partHints.file') : undefined}
            value={
              typeof picture[name] === 'string' || typeof picture[name] === 'number'
                ? picture[name]
                : ''
            }
            disabled={isLocked}
            errorMessage={problemText(problemOf(`${path}.${name}`))}
            onChange={(event) => change(name, event.target.value)}
          />
        ))}
      </div>
      <FieldProblem id={`${guideFieldIdOf(path)}-error`} isShown={wholeProblem !== undefined}>
        {wholeProblem}
      </FieldProblem>
    </fieldset>
  );
}

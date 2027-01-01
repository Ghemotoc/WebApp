/**
 * GuidePartList: a list inside a guide: the cards of a scenes block, the rows of a card, the points of
 * a line in time, the marks on a scene, the questions of a checklist or the rules of the challenge
 * (story S1-E11-125).
 *
 * Any number of items. In a translation nothing is added or removed: the English guide decides.
 * Who shows it: GuidePartFields. What it calls: CountedField for plain texts, and GuidePartFields again
 * for items with fields of their own.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { CountedField } from '@/features/website/components/staff/CountedField';
import { languageAttributes } from '@/lib/text-direction';

import { guideFieldIdOf } from '../../lib/guideForm';
import { emptyItemOf, isPartValue, type GuidePart } from '../../lib/guideParts';

import { GuidePartFields, type GuidePartContext } from './GuidePartFields';

/** What the list needs. */
interface GuidePartListProps extends GuidePartContext {
  part: Extract<GuidePart, { kind: 'texts' | 'items' }>;
  value: unknown;
  /** The list as the database names it ("steps.2.blocks.1.cards"). */
  path: string;
  scene?: string;
  onChange: (next: unknown[]) => void;
}

/** What one item needs. */
interface ListItemProps extends Omit<GuidePartListProps, 'value' | 'onChange'> {
  item: unknown;
  /** The item's place in words, such as "Card 2". */
  itemName: string;
  onChange: (next: unknown) => void;
}

/**
 * One item: a plain text, or its own fields.
 *
 * @returns the fields
 */
function ListItem({ part, item, itemName, path, onChange, ...context }: ListItemProps) {
  if (part.kind === 'texts') {
    return (
      <CountedField
        id={guideFieldIdOf(path)}
        label={itemName}
        value={typeof item === 'string' ? item : ''}
        isMultiline
        rows={2}
        {...languageAttributes(context.language)}
        serverProblem={context.problemOf(path)}
        onChange={onChange}
      />
    );
  }
  return (
    <fieldset className="m-0 flex flex-col gap-3 border-0 p-0">
      <legend className="mb-2 type-body font-semibold text-ink">{itemName}</legend>
      <GuidePartFields
        {...context}
        parts={part.parts}
        value={isPartValue(item) ? item : {}}
        path={path}
        onChange={onChange}
      />
    </fieldset>
  );
}

/**
 * Renders the list.
 *
 * @returns the items, the button that adds one and the list's own problem
 */
export function GuidePartList({ value, onChange, ...props }: GuidePartListProps) {
  const { part, path, isLocked, problemOf } = props;
  const { t } = useTranslation('guidesAdmin');
  const { t: tWebsite } = useTranslation('websiteAdmin');
  const items: unknown[] = Array.isArray(value) ? value : [];
  const problem = problemOf(path);
  const listId = guideFieldIdOf(path);
  const emptyItem = part.kind === 'items' ? emptyItemOf(part.parts) : '';
  return (
    <div className="flex flex-col gap-3">
      <ol aria-label={t(`parts.${part.name}`)} className="m-0 flex list-none flex-col gap-4 p-0">
        {items.map((item, index) => {
          const itemName = t(`places.${part.name}`, { number: index + 1 });
          return (
            // Items have no id of their own; their place is what the database names them by.
            <li key={index} className="flex flex-col gap-2 pl-4">
              <ListItem
                {...props}
                item={item}
                itemName={itemName}
                path={`${path}.${index + 1}`}
                onChange={(next) => onChange(items.map((old, at) => (at === index ? next : old)))}
              />
              {!isLocked && (
                <div>
                  <Button
                    variant="text"
                    aria-label={t('removeLabel', { name: itemName })}
                    onClick={() => onChange(items.filter((_, at) => at !== index))}
                  >
                    {t('removeStep')}
                  </Button>
                </div>
              )}
            </li>
          );
        })}
      </ol>
      {!isLocked && (
        <div>
          <Button
            id={listId}
            variant="secondary"
            aria-describedby={problem === null ? undefined : `${listId}-error`}
            onClick={() => onChange([...items, emptyItem])}
          >
            {t(`add.${part.name}`)}
          </Button>
        </div>
      )}
      <FieldProblem id={`${listId}-error`} isShown={problem !== null}>
        {tWebsite(`problems.${problem ?? 'invalid'}`, {
          defaultValue: tWebsite('problems.invalid'),
        })}
      </FieldProblem>
    </div>
  );
}

/**
 * GuideBlocksFields: the visual blocks of one step: pick a type, fill in its form, move it up or remove
 * it (story S1-E11-125: "pick a ready block and fill in a form", so a guide needs no designer).
 *
 * In a translation the blocks are the English ones: only their words are written here.
 * Who shows it: GuideStepsFields. What it calls: GuidePartFields, with the fields lib/guideParts.ts
 * lists for each type.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { Select } from '@/components/ui/Select';
import { guideBlockTypes, type GuideBlock, type GuideBlockType } from '@/schemas/guideBlocks';

import { guideFieldIdOf } from '../../lib/guideForm';
import { emptyBlockOf, guideBlockParts } from '../../lib/guideParts';

import { GuidePartFields, type GuidePartContext } from './GuidePartFields';

/** What the blocks of a step need. */
interface GuideBlocksFieldsProps extends GuidePartContext {
  blocks: GuideBlock[];
  /** The list as the database names it ("steps.2.blocks"). */
  path: string;
  onChange: (next: GuideBlock[]) => void;
}

/** What one block needs. */
interface BlockProps extends GuideBlocksFieldsProps {
  block: GuideBlock;
  /** Its place in the list, counted from 0. */
  index: number;
}

/**
 * Move up and Remove, for a guide in English.
 *
 * @returns the buttons
 */
function BlockButtons({ blocks, index, name, onChange }: BlockProps & { name: string }) {
  const { t } = useTranslation('guidesAdmin');
  /** The blocks with this one before the block above it. */
  const movedUp = () => {
    const others = blocks.filter((_, at) => at !== index);
    return [
      ...others.slice(0, index - 1),
      ...blocks.slice(index, index + 1),
      ...others.slice(index - 1),
    ];
  };
  return (
    <div className="flex flex-wrap gap-4">
      {index > 0 && (
        <Button
          variant="text"
          aria-label={t('blocks.moveUpLabel', { name })}
          onClick={() => onChange(movedUp())}
        >
          {t('blocks.moveUp')}
        </Button>
      )}
      <Button
        variant="text"
        aria-label={t('removeLabel', { name })}
        onClick={() => onChange(blocks.filter((_, at) => at !== index))}
      >
        {t('removeStep')}
      </Button>
    </div>
  );
}

/**
 * One block: its type, its fields and its buttons.
 *
 * @returns the box
 */
function BlockFields(props: BlockProps) {
  const { t } = useTranslation('guidesAdmin');
  const { blocks, block, index, path, onChange, ...context } = props;
  const name = `${t('places.blocks', { number: index + 1 })}: ${t(`blocks.types.${block.type}`)}`;
  return (
    <li>
      <fieldset className="m-0 flex flex-col gap-4 rounded-card border border-border bg-surface p-4">
        {/* float: a legend otherwise sits on the box's edge. */}
        <legend className="float-left w-full p-0 type-body font-semibold text-ink-heading">
          {name}
        </legend>
        <GuidePartFields
          {...context}
          parts={guideBlockParts[block.type]}
          value={{ ...block }}
          path={`${path}.${index + 1}`}
          onChange={(next) =>
            onChange(
              blocks.map((old, at) => (at === index ? (next as unknown as GuideBlock) : old)),
            )
          }
        />
        {!context.isLocked && <BlockButtons {...props} name={name} />}
      </fieldset>
    </li>
  );
}

/**
 * The type to add and its button.
 *
 * @returns the drop-down and Add
 */
function AddBlock({ path, onAdd }: { path: string; onAdd: (type: GuideBlockType) => void }) {
  const { t } = useTranslation('guidesAdmin');
  const [type, setType] = useState<GuideBlockType>(guideBlockTypes[0]);
  return (
    <div className="flex flex-wrap items-end gap-3">
      <Select
        id={`${guideFieldIdOf(path)}-type`}
        label={t('blocks.type')}
        isLabelAbove
        options={guideBlockTypes.map((one) => ({ value: one, label: t(`blocks.types.${one}`) }))}
        value={type}
        onChange={(picked) => setType(picked as GuideBlockType)}
      />
      <Button variant="secondary" onClick={() => onAdd(type)}>
        {t('blocks.add')}
      </Button>
    </div>
  );
}

/**
 * Renders the blocks of a step.
 *
 * @returns the blocks and the way to add one; nothing for a translated step without blocks
 */
export function GuideBlocksFields(props: GuideBlocksFieldsProps) {
  const { blocks, path, isLocked, problemOf, onChange } = props;
  const { t: tWebsite } = useTranslation('websiteAdmin');
  const problem = problemOf(path);
  const listId = guideFieldIdOf(path);
  return (
    // tabIndex -1: a refused publish moves the focus here when the blocks differ from English.
    <div id={listId} tabIndex={-1} className="flex flex-col gap-4">
      {blocks.length > 0 && (
        <ol className="m-0 flex list-none flex-col gap-4 p-0">
          {blocks.map((block, index) => (
            <BlockFields key={index} {...props} block={block} index={index} />
          ))}
        </ol>
      )}
      <FieldProblem id={`${listId}-error`} isShown={problem !== null}>
        {tWebsite(`problems.${problem ?? 'invalid'}`, {
          defaultValue: tWebsite('problems.invalid'),
        })}
      </FieldProblem>
      {!isLocked && (
        <AddBlock path={path} onAdd={(type) => onChange([...blocks, emptyBlockOf(type)])} />
      )}
    </div>
  );
}

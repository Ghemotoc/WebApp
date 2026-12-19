/**
 * ToolRowsEditor: the Tools box of a How-to chapter (COOK-3a, board K02): one field a tool ("try
 * square", "two clamps"), and "Add tool" under them. Tools are optional: a guide can need none.
 *
 * Readers see the tools beside the materials as a list they can tick (COOK-3b).
 * Who uses it: HowToFieldsEditor. What it calls: TextInput, Button and RecipeRowButtons.
 */
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { TextInput } from '@/components/ui/TextInput';
import { ActionIcon } from '@/components/icons/ActionIcon';

import { useFocusAfterAdd } from '../hooks/useFocusAfterAdd';
import type { HowToFieldsState } from '../hooks/useHowToFields';
import { MAXIMUM_TOOLS, type ToolDraft } from '../lib/howToDraft';
import { moveRow, newRowKey } from '../lib/recipeDraft';
import { useEditorTranslation } from '../registerEditorTranslations';

import { RecipeRowButtons } from './RecipeRowButtons';

/** The most characters a tool's name takes (the schema's 120). */
const MAXIMUM_TOOL_LENGTH = 120;

/** One tool with its buttons. */
function ToolRow(props: { tool: ToolDraft; index: number; howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  const { tool, index, howTo } = props;
  const rowName = t('howTo.tool', { number: index + 1 });
  return (
    <li className="flex flex-col gap-3 border-b border-hairline pb-4">
      <TextInput
        id={`how-to-tool-${tool.key}`}
        label={rowName}
        value={tool.text}
        maxLength={MAXIMUM_TOOL_LENGTH}
        autoComplete="off"
        onChange={(event) =>
          howTo.update((current) => ({
            ...current,
            tools: current.tools.map((each) =>
              each.key === tool.key ? { ...each, text: event.target.value } : each,
            ),
          }))
        }
      />
      <RecipeRowButtons
        rowName={rowName}
        index={index}
        count={howTo.draft.tools.length}
        onMove={(step) =>
          howTo.update((current) => ({ ...current, tools: moveRow(current.tools, index, step) }))
        }
        onRemove={() =>
          howTo.update((current) => ({
            ...current,
            tools: current.tools.filter((each) => each.key !== tool.key),
          }))
        }
      />
    </li>
  );
}

/**
 * Renders the Tools box.
 *
 * @param props.howTo - the guide's state (useHowToFields)
 * @returns the heading, the tools and "Add tool"
 */
export function ToolRowsEditor({ howTo }: { howTo: HowToFieldsState }) {
  const { t } = useEditorTranslation();
  const focusSoon = useFocusAfterAdd();
  const tools = howTo.draft.tools;
  const isFull = tools.length >= MAXIMUM_TOOLS;
  /** Adds an empty tool and puts the focus in it. */
  function addTool() {
    if (isFull) return;
    const key = newRowKey();
    howTo.update((current) => ({ ...current, tools: [...current.tools, { key, text: '' }] }));
    focusSoon(`how-to-tool-${key}`);
  }
  return (
    <section aria-labelledby="how-to-tools-heading" className="flex flex-col gap-4">
      <h2 id="how-to-tools-heading" className="m-0 type-subheading text-ink-heading">
        {t('howTo.tools')}
      </h2>
      {tools.length > 0 && (
        <ol className="m-0 flex list-none flex-col gap-4 p-0">
          {tools.map((tool, index) => (
            <ToolRow key={tool.key} tool={tool} index={index} howTo={howTo} />
          ))}
        </ol>
      )}
      <ButtonRow>
        <Button variant="secondary" aria-disabled={isFull} onClick={addTool}>
          <ActionIcon name="plus" aria-hidden="true" />
          {t('howTo.addTool')}
        </Button>
      </ButtonRow>
    </section>
  );
}

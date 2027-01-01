/**
 * PromptHelper: the two questions of "Help me pick" on the card at the top of /prompts: what
 * somebody is in the mood for, then which topic (S1-E11-129; helper.html of the approved drawings).
 *
 * Who shows it: PromptCard. What it calls: PickerQuestion, and topicsWithPrompts, so it never offers
 * a topic without a prompt.
 */
import { buttonClassName } from '@/components/ui/buttonStyles';
import { chipClassName } from '@/components/ui/chipStyles';
import { PickerQuestion } from '@/components/ui/PickerQuestion';
import {
  topicsWithPrompts,
  writingKinds,
  type TopicCounts,
  type WritingKind,
} from '@/lib/promptLibrary';

import type { PromptPicker } from '../hooks/usePromptPicker';
import { usePromptsSay, usePromptsTranslation } from '../registerPromptsTranslations';

/** The words of the second question for each kind. */
const topicQuestions = {
  story: 'helper.kindStory',
  poem: 'helper.kindPoem',
  play: 'helper.kindPlay',
} as const satisfies Record<WritingKind, string>;

/** What the questions need. */
interface PromptHelperProps {
  picker: PromptPicker;
  topics: TopicCounts;
}

/**
 * The way back to the step before.
 *
 * @param props.onPress - goes back
 * @returns the button
 */
function BackButton({ onPress }: { onPress: () => void }) {
  const { t } = usePromptsTranslation();
  return (
    <button
      type="button"
      onClick={onPress}
      className={buttonClassName({ variant: 'text' }, 'mt-4 self-start')}
    >
      {t('helper.back')}
    </button>
  );
}

/**
 * The first question: a story, a poem or a play.
 *
 * @returns the question with a button for each kind that has prompts
 */
function KindQuestion({ picker, topics }: PromptHelperProps) {
  const { t } = usePromptsTranslation();
  const kinds = writingKinds.filter((kind) => topicsWithPrompts(topics, kind).length > 0);
  return (
    <PickerQuestion
      level={2}
      stepLine={t('helper.step', { n: 1, m: 2 })}
      question={t('helper.mood')}
      takesFocus
    >
      <div className="mt-5 flex flex-col gap-2">
        {kinds.map((kind) => (
          <button
            key={kind}
            type="button"
            onClick={() => picker.pickKind(kind)}
            className={buttonClassName({ variant: 'secondary' }, 'justify-start')}
          >
            {t(`helper.${kind}`)}
          </button>
        ))}
      </div>
      <BackButton onPress={picker.close} />
    </PickerQuestion>
  );
}

/**
 * The second question: any topic first, then the topics that have a prompt.
 *
 * @returns the question with its chips
 */
function TopicQuestion({ picker, topics, kind }: PromptHelperProps & { kind: WritingKind }) {
  const { t } = usePromptsTranslation();
  const say = usePromptsSay();
  return (
    <PickerQuestion
      level={2}
      stepLine={t('helper.step', { n: 2, m: 2 })}
      question={t(topicQuestions[kind])}
      takesFocus
    >
      <div className="mt-5 flex flex-wrap gap-2">
        <button type="button" onClick={() => picker.pickTopic(null)} className={chipClassName(false)}>
          {t('helper.anyKind')}
        </button>
        {topicsWithPrompts(topics, kind).map((topic) => (
          <button
            key={topic}
            type="button"
            onClick={() => picker.pickTopic(topic)}
            className={chipClassName(false)}
          >
            {say(`topics.${kind}.${topic}.label`)}
          </button>
        ))}
      </div>
      <BackButton onPress={picker.start} />
    </PickerQuestion>
  );
}

/**
 * Renders the question on show.
 *
 * @returns the question
 */
export function PromptHelper({ picker, topics }: PromptHelperProps) {
  // The key starts each question afresh, so its heading takes the focus.
  return picker.step === 'topic' && picker.kind !== null ? (
    <TopicQuestion key="topic" picker={picker} topics={topics} kind={picker.kind} />
  ) : (
    <KindQuestion key="kind" picker={picker} topics={topics} />
  );
}

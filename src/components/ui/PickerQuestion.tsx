/**
 * PickerQuestion: one question of "Help me pick": which step it is, the question as the heading, its
 * answers and the way back (S1-E3-28 and S1-E11-129; Robert, 31 Dec 2026, 23:42 UTC: "I really
 * enjoy the wizard that you had there").
 *
 * Who shows it: HelpMePick (names for characters) and PromptHelper (writing prompts). What it calls:
 * nothing.
 */
import { useEffect, useRef, type ReactNode } from 'react';

/** What a question needs. */
interface PickerQuestionProps {
  /** "1 of 2". */
  stepLine: string;
  question: string;
  /**
   * True once somebody has pressed something: the focus then moves to the new question, but never
   * while the page loads.
   */
  takesFocus: boolean;
  /** The heading's level in the page; 3 when left out. */
  level?: 2 | 3;
  /** The answers. */
  children: ReactNode;
}

/**
 * Renders the question.
 *
 * @returns the step, the question and the answers
 */
export function PickerQuestion(props: PickerQuestionProps) {
  const { takesFocus } = props;
  const headingRef = useRef<HTMLHeadingElement>(null);
  const Heading = props.level === 2 ? 'h2' : 'h3';
  useEffect(() => {
    if (takesFocus) headingRef.current?.focus({ preventScroll: true });
  }, [takesFocus]);
  return (
    <div className="flex min-w-0 flex-col">
      <p className="m-0 mb-2 type-meta text-on-card">{props.stepLine}</p>
      <Heading ref={headingRef} tabIndex={-1} className="m-0 type-heading text-on-card">
        {props.question}
      </Heading>
      {props.children}
    </div>
  );
}

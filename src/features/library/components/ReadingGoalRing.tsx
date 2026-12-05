/**
 * ReadingGoalRing: the 56 px ring of the reading goal, "3/5" in the middle (boards A01 and C01,
 * kit .goal; NEWLOOK reading goal).
 *
 * A drawing only: it is hidden from screen readers, because the words beside it ("3 of 5 stories
 * this month") say the same. The colours come from the .tmc-goal-ring classes in index.css.
 * Who shows it: HomeWritingWeek on Home and ReadingGoalBox in the Library.
 * What it calls: ringFillLength() in api/readingGoal.ts.
 */
import { ringCircumference, ringFillLength } from '../api/readingGoal';

/** What the ring needs. */
interface ReadingGoalRingProps {
  /** Stories finished this month. */
  done: number;
  /** Stories the goal asks for; 0 draws an empty ring (board C08, before a goal is set). */
  goal: number;
}

/**
 * Renders the ring.
 *
 * @returns the SVG
 */
export function ReadingGoalRing({ done, goal }: ReadingGoalRingProps) {
  // The arc starts at the top (rotated a quarter turn back) and runs clockwise.
  const fill = ringFillLength(done, goal);
  return (
    <svg className="tmc-goal-ring" width="56" height="56" viewBox="0 0 56 56" aria-hidden="true">
      <circle className="tmc-goal-ring__track" cx="28" cy="28" r="23" fill="none" strokeWidth="6" />
      <circle
        className="tmc-goal-ring__arc"
        cx="28"
        cy="28"
        r="23"
        fill="none"
        strokeWidth="6"
        strokeLinecap="round"
        strokeDasharray={`${fill} ${ringCircumference}`}
        transform="rotate(-90 28 28)"
      />
      <text className="tmc-goal-ring__words" x="28" y="33" textAnchor="middle">
        {`${done}/${goal}`}
      </text>
    </svg>
  );
}

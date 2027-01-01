/**
 * GuideReading: a guide's contents and its steps (boards A13n-Guide and A13n-GuidePhone; story
 * S1-E11-123).
 *
 * From 1200 px the contents stand in a 256 px column beside the steps, 80 px apart; under it they
 * are a bar on top of them. Both stay in sight while the steps go by and leave with the last one,
 * because each sticks inside the box it shares with the steps.
 * Who shows it: GuidePage. What it calls: useStepInView, useHeaderHeight, GuideContents,
 * GuideContentsBar and GuideSteps.
 */
import type { GuideContent } from '@/schemas/guides';

import { useHeaderHeight } from '../hooks/useHeaderHeight';
import { useStepInView } from '../hooks/useStepInView';
import { GuideContents } from './GuideContents';
import { GuideContentsBar } from './GuideContentsBar';
import { GuideSteps } from './GuideSteps';

/** What the reading part needs. */
interface GuideReadingProps {
  content: GuideContent;
  /** The guide's language. */
  language: string;
}

/**
 * Renders the contents and the steps.
 *
 * @param props.content - the live guide's words
 * @param props.language - the language they are in
 * @returns the grid
 */
export function GuideReading({ content, language }: GuideReadingProps) {
  const { steps } = content;
  // Step 1: the step being read, and the header both kinds of contents stay under.
  const currentStep = useStepInView(steps.length);
  const headerHeight = useHeaderHeight();
  const shared = { steps, currentStep, language, headerHeight };
  // Step 2: a guide without steps has no contents to show.
  const hasContents = steps.length > 0;
  return (
    <div className="grid grid-cols-1 min-[1200px]:grid-cols-[256px_minmax(0,1fr)] min-[1200px]:gap-20">
      {hasContents && (
        <GuideContents
          {...shared}
          challengeTitle={content.tryIt.title}
          className="hidden min-[1200px]:flex"
        />
      )}
      <div className="flex min-w-0 flex-col gap-8 min-[1200px]:col-start-2">
        {hasContents && <GuideContentsBar {...shared} className="min-[1200px]:hidden" />}
        <GuideSteps intro={content.intro} steps={steps} language={language} />
      </div>
    </div>
  );
}

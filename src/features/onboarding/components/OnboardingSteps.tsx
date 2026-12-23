/**
 * OnboardingSteps: the two or three setup steps, one at a time (story S1-E2-06; board
 * Onboarding 2.5).
 *
 * Who shows it: OnboardingPage, while setup is due. What it shows:
 * - step 1, NameStep (username if missing, language, county);
 * - step 2, LikesStep (what they like to read and write, topics);
 * - step 3, SafetyStep, only for the 13-to-15 and 16-to-17 age groups (criterion 3).
 * Adults get two steps. Setup never asks whether someone is a teacher (BUGS, Robert, 12 Dec 2026:
 * "You should not ask that"; it replaces S1-E2-11's optional step 3 for adults): a teacher asks
 * for the Teacher badge in Settings › Teacher badge.
 * Finishing calls finish_onboarding() and goes to Discover. When the step changes, focus moves
 * to the new step's heading, so a keyboard or screen reader user starts at its top (WCAG 2.4.3).
 */
import { useEffect, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useNavigate } from 'react-router';

import { takePathAfterSignUp } from '@/features/auth/lib/pathAfterSignUp';

import type { MyOnboarding } from '../api/onboarding';
import type { useMyOnboarding } from '../hooks/useMyOnboarding';

import { LikesStep } from './LikesStep';
import { NameStep } from './NameStep';
import { SafetyStep } from './SafetyStep';
import { StepHeader } from './StepHeader';
import { errorShownByHook } from '@/lib/errorShownByHook';

/** Which step 3 the person gets, by age group, or none. */
type StepThree = 'safety' | null;

/** The heading key of steps 1 and 2, then of each kind of step 3. */
const stepHeadingKeys = ['onboarding.name.heading', 'onboarding.likes.heading'];
const stepThreeHeadingKeys = {
  safety: 'onboarding.safety.heading',
};

/**
 * Which step 3 the person gets: the safety step for under-18s (S1-E2-06 criterion 3), and none
 * for adults or while the age group is unknown (no teacher question, BUGS, 12 Dec 2026).
 *
 * @returns 'safety' or null
 */
function stepThreeFor(onboarding: MyOnboarding): StepThree {
  const isUnder18 = onboarding.ageBand === '13_to_15' || onboarding.ageBand === '16_to_17';
  return isUnder18 ? 'safety' : null;
}

/**
 * The heading key of a step.
 *
 * @param hasHandle - true once the account has a username
 *
 * @returns the key
 */
function headingKeyFor(step: number, stepThree: StepThree, hasHandle: boolean): string {
  // With the username chosen at sign-up, step 1 holds no name, so its heading names none (S1-E3-19).
  if (step === 1 && hasHandle) return 'onboarding.name.headingLanguage';
  if (step === 3 && stepThree !== null) return stepThreeHeadingKeys[stepThree];
  return stepHeadingKeys[step - 1] ?? '';
}

/**
 * Moves focus to the step's heading whenever the step changes (not on the first render, where
 * the page's own heading comes first).
 */
function useFocusOnStepChange(step: number, headingId: string) {
  const firstStep = useRef(step);
  useEffect(() => {
    if (step === firstStep.current) return;
    document.getElementById(headingId)?.focus();
  }, [step, headingId]);
}

/**
 * Renders the current step.
 *
 * @param props.onboarding - the person's setup
 * @param props.state - useMyOnboarding's result
 * @returns the step's section
 */
export function OnboardingSteps(props: {
  onboarding: MyOnboarding;
  state: ReturnType<typeof useMyOnboarding>;
}) {
  const { t } = useTranslation('account');
  const navigate = useNavigate();
  const [step, setStep] = useState(1);
  const stepThree = stepThreeFor(props.onboarding);
  const total = stepThree === null ? 2 : 3;
  const headingId = `onboarding-step-${step}`;
  useFocusOnStepChange(step, headingId);

  /**
   * Marks setup done, then opens Discover with the new "Picked for you" shelf, or the page the
   * member joined from (a campaign's landing page remembers its own, BOOKS-A10).
   */
  async function finish() {
    await props.state.save({ kind: 'finish' });
    await navigate(takePathAfterSignUp('/discover'));
  }
  const onFinish = () => void finish().catch(errorShownByHook);

  return (
    <section aria-labelledby={headingId} className="flex flex-col gap-4">
      <StepHeader
        step={step}
        total={total}
        title={t(headingKeyFor(step, stepThree, props.onboarding.hasHandle))}
        headingId={headingId}
        stepThree={step === 3 ? stepThree : null}
      />
      {step === 1 && (
        <NameStep onboarding={props.onboarding} state={props.state} onNext={() => setStep(2)} />
      )}
      {step === 2 && (
        <LikesStep
          onboarding={props.onboarding}
          state={props.state}
          isLast={total === 2}
          onBack={() => setStep(1)}
          onNext={total === 2 ? onFinish : () => setStep(3)}
        />
      )}
      {step === 3 && stepThree === 'safety' && (
        <SafetyStep
          onboarding={props.onboarding}
          state={props.state}
          onFinish={onFinish}
          onBack={() => setStep(2)}
        />
      )}
    </section>
  );
}

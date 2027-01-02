/**
 * The sign-up form's rules, shared by the form and (later) any edge function that checks the same
 * answers (story S1-E2-01; architecture 1.5: one zod schema in the browser and on the server).
 *
 * Who uses it: SignUpForm (src/features/auth/components/) checks the answers before sending them.
 * The database checks them again in the sign-up trigger (supabase/migrations/…_s1_e2_01_sign_up_trigger.sql),
 * because the screen is never the protection (architecture 1.1, principle 3).
 * Each message is a translation key in src/locales/<language>/auth.json, so the form shows it in
 * the reader's language.
 */
import { z } from 'zod';

import { readBirthDate, romanianDay } from '@/lib/birthDate';
import { shortestHandle } from '@/lib/shortestHandle';

/** At least 10 characters (canvas 2.1; also set in supabase/config.toml and on staging). */
export const minimumPasswordLength = 10;

/** How the person wants to sign in: a password, or a link emailed to them each time. */
export type SignUpMethod = 'password' | 'link';

/** The answers on the form. */
export const signUpSchema = z
  .object({
    method: z.enum(['password', 'link']),
    email: z.email('signUp.errors.emailInvalid'),
    // The username, chosen here since 25 Oct 2026 (Robert): 3 to 30 characters, or 2 in
    // Chinese, Japanese and Korean (S1-E18-48), checked in full by check_handle() before sending and again by the sign-up trigger. Its problem is a
    // check_handle() answer ("too_short"), which the username field turns into words.
    handle: z.string().refine((value) => [...value].length >= shortestHandle(value), 'too_short'),
    // One password field, no second copy (board H01d; DESIGN brief 12 Dec 2026, Robert 07:34 UTC):
    // the eye button shows what was typed, so a typo is seen there.
    password: z.string(),
    // The full date of birth as three boxes (DOB-1; Robert, 9 Dec 2026): the day and year as
    // typed, the month '1' to '12'. birthDateProblem() below checks they make a real day in the
    // past, outside the schema, so the date's problem shows together with every other field's.
    birthDay: z.string(),
    birthMonth: z.string(),
    birthYear: z.string(),
    // The country of the connection, never asked (AUD-2; Robert, 12 Dec 2026, 05:21 UTC): the form
    // uses it only to refuse early as the database will; '' when the connection's country is
    // unknown. The database reads the signed token instead, never this value.
    country: z.string().regex(/^([A-Z]{2})?$/),
    // A region with its own age law (Quebec, Florida …); always '' until AUD-2b reads it from the
    // connection.
    legalRegion: z.string(),
    // Joining is agreeing to the Terms: a line sits right above "Join free", with no tick-box
    // (LEGAL, 12 Dec 2026: contract, not consent). The form sends true once Join free is pressed;
    // the sign-up trigger records the Terms and Privacy versions shown, with the time.
    acceptsTerms: z.literal(true, 'signUp.errors.termsNotAccepted'),
    // While the waiting list is on (WAITLIST-1): "write, read or both", '' until answered. The
    // form asks for it only then (useSignUpForm), so the schema allows ''.
    waitlistInterest: z.enum(['', 'write', 'read', 'both']),
    // The separate opt-in for occasional news; the database keeps it only for an adult (Q50).
    newsEmails: z.boolean(),
  })
  .superRefine((answers, context) => {
    // A password is checked only when the person chose one; the emailed link needs none.
    if (answers.method === 'link') return;
    if (answers.password.length < minimumPasswordLength) {
      context.addIssue({
        code: 'custom',
        path: ['password'],
        message: 'signUp.errors.passwordTooShort',
      });
    }
  });

/** The answers once they pass the rules. */
export type SignUpAnswers = z.infer<typeof signUpSchema>;

/** One message per field that failed, as translation keys. */
export type SignUpProblems = Partial<Record<keyof SignUpAnswers, string>>;

/**
 * What is wrong with the date of birth, if anything: a box left empty, or boxes that make no real
 * day before today (31 February, a day in the future, a year before 1900). DOB-1.
 *
 * @param answers - what the form holds
 * @returns a translation key, or undefined when the date is fine
 */
export function birthDateProblem(answers: {
  birthDay?: string;
  birthMonth?: string;
  birthYear?: string;
}): string | undefined {
  // A box missing from the answers counts as empty.
  const day = answers.birthDay ?? '';
  const month = answers.birthMonth ?? '';
  const year = answers.birthYear ?? '';
  if ([day, month, year].some((part) => part.trim() === ''))
    return 'signUp.errors.birthDateMissing';
  const birthDate = readBirthDate(day, month, year, romanianDay());
  return birthDate === null ? 'signUp.errors.birthDateInvalid' : undefined;
}

/**
 * Checks the answers and lists the first problem of each field.
 *
 * @param answers - what the form holds
 * @returns the problems (an empty object when everything is fine)
 */
export function findSignUpProblems(answers: unknown): SignUpProblems {
  const result = signUpSchema.safeParse(answers);
  const problems: SignUpProblems = {};
  // The date of birth first: one message for the three boxes, focused on the day (DOB-1).
  const dateProblem = birthDateProblem((answers ?? {}) as Parameters<typeof birthDateProblem>[0]);
  if (dateProblem !== undefined) problems.birthDay = dateProblem;
  if (!result.success) {
    for (const issue of result.error.issues) {
      const field = issue.path[0] as keyof SignUpAnswers;
      problems[field] ??= issue.message;
    }
  }
  return problems;
}

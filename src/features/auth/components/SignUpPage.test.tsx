/**
 * Tests for the sign-up screen (story S1-E2-01, with the username from S1-E2-04). The data hooks
 * get fixed answers; Supabase Auth and the sign-up trigger are tested in
 * supabase/tests/database/023 and 157 and in e2e/sign-up.spec.ts.
 */
import { act, fireEvent, screen, waitFor } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { checkHandle } from '@/features/account/api/accountNames';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { useLegalVersions } from '@/features/legal/hooks/useLegalVersions';
import { romanianDay } from '@/lib/birthDate';
import { renderWithProviders } from '@/test/renderWithProviders';

import { signUp } from '../api/signUp';
import { useAgeRules } from '../hooks/useAgeRules';
import { useInviteCheck } from '../hooks/useInviteCheck';
import { checkPasswordLeak } from '../lib/passwordLeak';

import { inviteRuleWaitMilliseconds } from '../hooks/useInviteRule';
import { SignUpPage } from './SignUpPage';

vi.mock('@/features/account/api/accountNames', () => ({ checkHandle: vi.fn() }));
vi.mock('@/features/flags/hooks/useFeatureFlags', () => ({ useFeatureFlags: vi.fn() }));
vi.mock('@/features/legal/hooks/useLegalVersions', () => ({ useLegalVersions: vi.fn() }));
vi.mock('../hooks/useInviteCheck', () => ({ useInviteCheck: vi.fn() }));
vi.mock('../hooks/useAgeRules', () => ({ useAgeRules: vi.fn() }));
vi.mock('../lib/passwordLeak', () => ({ checkPasswordLeak: vi.fn() }));
vi.mock('../api/signUp', async (importOriginal) => ({
  ...(await importOriginal<typeof import('../api/signUp')>()),
  signUp: vi.fn(),
}));
vi.mock('@/lib/supabase', () => ({ getSupabaseClient: vi.fn(async () => ({})) }));

/** Sets the flags as in March: invite only, adults only. */
function marchFlags() {
  vi.mocked(useFeatureFlags).mockReturnValue({
    isOn: (key: string) => key === 'invite_only' || key === 'adults_only',
    isLoaded: true,
    hasFailed: false,
  });
}

/** The invite check's answer for the code in the address. */
function inviteAnswer(status: 'valid' | 'ended' | 'unknown' | null) {
  vi.mocked(useInviteCheck).mockReturnValue({
    isPending: status === null,
    isError: false,
    data: status ?? undefined,
  } as unknown as ReturnType<typeof useInviteCheck>);
}

/** A few of the age rules by country (MARKETS-1), as country_age_rules holds them. */
function ageRule(
  country: string,
  region: string,
  consentBelow: number,
  blockedBelow: number | null,
) {
  return {
    id: `${country}${region}`,
    countryCode: country,
    regionCode: region,
    name: country,
    regionName: region === 'QC' ? 'Quebec' : '',
    minimumAge: 13,
    parentalConsentBelow: consentBelow,
    signupBlockedBelow: blockedBelow,
    legalBasis: '',
    source: '',
    dateChecked: '2026-11-06',
    confidence: 'high' as const,
    status: 'to_verify' as const,
    notes: '',
  };
}
const ageRules = [
  ageRule('ZZ', '', 16, null),
  ageRule('RO', '', 16, null),
  ageRule('CA', '', 13, null),
  ageRule('CA', 'QC', 14, null),
  ageRule('US', '', 13, null),
  ageRule('US', 'ZZ', 18, 14),
  ageRule('AU', '', 15, 16),
];

/** Opens sign-up at an address. */
function openSignUp(path: string) {
  const router = createMemoryRouter(
    [
      { path: '/sign-up', element: <SignUpPage /> },
      { path: '/join/:code', element: <SignUpPage /> },
    ],
    { initialEntries: [path] },
  );
  return renderWithProviders(<RouterProvider router={router} />, 'en');
}

/**
 * Types a date of birth into the Day, Month and Year boxes (DOB-1).
 *
 * @param day - the day, as typed
 * @param month - the month number, '1' to '12' ('' leaves the drop-down unchosen)
 * @param year - the year, as typed
 */
function typeBirthDate(day: string, month: string, year: string) {
  fireEvent.change(screen.getByLabelText('Day'), { target: { value: day } });
  fireEvent.change(screen.getByLabelText('Month'), { target: { value: month } });
  fireEvent.change(screen.getByLabelText('Year'), { target: { value: year } });
}

/**
 * A 1 January that makes the person this old today (their birthday has passed this year).
 * The year is Romania's, like the age rule's: on 31 December it changes two hours before UTC.
 */
function bornYearsAgo(years: number) {
  typeBirthDate('1', '1', String(romanianDay().year - years));
}

/** Fills the whole form correctly. */
function fillForm() {
  fireEvent.change(screen.getByLabelText('Email'), { target: { value: 'new.writer@example.com' } });
  fireEvent.change(screen.getByLabelText('Username'), { target: { value: 'new.writer' } });
  fireEvent.change(screen.getByLabelText('Password'), { target: { value: 'a long passphrase' } });
  typeBirthDate('14', '3', '1990');
}

/**
 * Makes /api/signup-context answer with this country, as Cloudflare would for the connection
 * (AUD-2: the only place the country comes from).
 *
 * @param country - the two-letter code
 */
function connectionCountry(country: string) {
  vi.stubGlobal(
    'fetch',
    vi.fn(
      async () =>
        new Response(JSON.stringify({ country, token: null, ipToken: null }), { status: 200 }),
    ),
  );
}

/** Waits until the form has asked /api/signup-context and read its answer. */
async function connectionCountryKnown() {
  await waitFor(() => expect(globalThis.fetch).toHaveBeenCalled());
  await new Promise((resolve) => setTimeout(resolve, 0));
}

beforeEach(() => {
  vi.unstubAllGlobals();
  vi.clearAllMocks();
  marchFlags();
  vi.mocked(useLegalVersions).mockImplementation(
    (slug: string) =>
      ({
        isError: false,
        data: [
          {
            id: `${slug}-en`,
            version_label: '0.1',
            language: 'en',
            published_at: '2026-10-17T12:00:00Z',
          },
        ],
      }) as unknown as ReturnType<typeof useLegalVersions>,
  );
  vi.mocked(checkPasswordLeak).mockResolvedValue('not_leaked');
  vi.mocked(checkHandle).mockResolvedValue('ok');
  vi.mocked(useAgeRules).mockReturnValue({ data: ageRules } as unknown as ReturnType<
    typeof useAgeRules
  >);
});

describe('SignUpPage while the test is invite only', () => {
  it('without a code, explains the test is by invitation and shows no form', () => {
    inviteAnswer(null);
    openSignUp('/sign-up');
    expect(screen.getByRole('heading', { name: 'The test is by invitation' })).toBeInTheDocument();
    expect(screen.queryByRole('form', { name: 'Join with email' })).not.toBeInTheDocument();
  });

  it('with an ended code, says the invitation has ended', () => {
    inviteAnswer('ended');
    openSignUp('/join/EXPIRED');
    expect(screen.getByText(/This invitation ended\. Ask for a new one/)).toBeInTheDocument();
  });

  it('with a working code, shows the form with only the fields the story allows', () => {
    inviteAnswer('valid');
    openSignUp('/join/GOOD');
    const form = screen.getByRole('form', { name: 'Join with email' });
    expect(form).toBeInTheDocument();
    expect(screen.getByLabelText('Email')).toBeInTheDocument();
    expect(screen.getByLabelText('Username')).toBeInTheDocument();
    expect(screen.getByLabelText('Password')).toBeInTheDocument();
    expect(screen.queryByLabelText('Confirm password')).not.toBeInTheDocument();
    expect(screen.getByRole('group', { name: /Date of birth/ })).toBeInTheDocument();
    // No tick-box: the Terms line sits above "Join free" (LEGAL, 12 Dec 2026).
    expect(screen.queryByRole('checkbox')).not.toBeInTheDocument();
    expect(screen.getByText(/By joining you agree to the/)).toBeInTheDocument();
    expect(screen.queryByLabelText(/pen name/i)).not.toBeInTheDocument();
  });

  it('shows the join band beside the form, with no steps and no age check step', () => {
    inviteAnswer('valid');
    openSignUp('/join/GOOD');
    expect(screen.getByRole('heading', { level: 1 })).toHaveTextContent('Say hi.');
    expect(screen.queryByText('Age check')).not.toBeInTheDocument();
    expect(screen.queryByText('Profile')).not.toBeInTheDocument();
  });
});

describe('the sign-up form', () => {
  beforeEach(() => inviteAnswer('valid'));

  it('refuses a 9-character password with a plain message', async () => {
    openSignUp('/join/GOOD');
    fillForm();
    fireEvent.change(screen.getByLabelText('Password'), { target: { value: '123456789' } });
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(await screen.findByText('Use at least 10 characters.')).toBeInTheDocument();
    expect(signUp).not.toHaveBeenCalled();
  });

  it('refuses a leaked password', async () => {
    vi.mocked(checkPasswordLeak).mockResolvedValue('leaked');
    openSignUp('/join/GOOD');
    fillForm();
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(await screen.findByText(/was in a data leak/)).toBeInTheDocument();
    expect(signUp).not.toHaveBeenCalled();
  });

  it('sends the invite, the date of birth, the legal versions shown and the language, then says to check the email', async () => {
    openSignUp('/join/GOOD');
    fillForm();
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    await waitFor(() => expect(signUp).toHaveBeenCalled());
    expect(vi.mocked(signUp).mock.calls[0]?.[2]).toEqual({
      inviteCode: 'GOOD',
      termsVersionId: 'terms-en',
      privacyVersionId: 'privacy-en',
      locale: 'en',
      // No Pages Function in unit tests: the country is unknown, which the invited test admits.
      signupToken: null,
      signupRegionToken: null,
      signupIpToken: null,
      country: null,
      region: null,
      ageRules,
      isWaitlistOn: false,
      ageCheckCountries: [],
      isAgeCheckLive: false,
    });
    expect(vi.mocked(signUp).mock.calls[0]?.[1]).toMatchObject({
      birthDay: '14',
      birthMonth: '3',
      birthYear: '1990',
    });
    expect(await screen.findByText(/Link sent to new.writer@example.com/)).toBeInTheDocument();
  });

  it('sends the chosen username with the account (S1-E2-04)', async () => {
    openSignUp('/join/GOOD');
    fillForm();
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    await waitFor(() => expect(signUp).toHaveBeenCalled());
    expect(vi.mocked(signUp).mock.calls[0]?.[1]).toMatchObject({ handle: 'new.writer' });
  });

  it('refuses a username someone already has and sends nothing', async () => {
    vi.mocked(checkHandle).mockResolvedValue('taken');
    openSignUp('/join/GOOD');
    fillForm();
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(await screen.findAllByText(/Username taken/)).not.toHaveLength(0);
    expect(signUp).not.toHaveBeenCalled();
  });

  it('has no emailed-link choice: Email me a link and Email me a code live on Log in (board H01d)', () => {
    openSignUp('/join/GOOD');
    expect(
      screen.queryByRole('button', { name: 'Email me a log-in link instead' }),
    ).not.toBeInTheDocument();
  });

  it('links to the Terms and the Privacy notice in a new tab', () => {
    openSignUp('/join/GOOD');
    expect(screen.getByRole('link', { name: /^Terms/ })).toHaveAttribute('href', '/legal/terms');
    expect(screen.getByRole('link', { name: /^Privacy notice/ })).toHaveAttribute(
      'target',
      '_blank',
    );
  });
});

describe('a press before the page is ready (S1-E2-35)', () => {
  beforeEach(() => inviteAnswer('valid'));

  /**
   * Opens the page while the Terms and the Privacy notice are loading or failed.
   *
   * @param hasFailed - whether loading them failed
   * @returns arrive(), which brings them, and refetch, the call that loads them again
   */
  function openWithoutLegalTexts(hasFailed: boolean) {
    const ready = vi.mocked(useLegalVersions).getMockImplementation();
    const refetch = vi.fn().mockResolvedValue({});
    const missing = { isError: hasFailed, data: undefined, refetch };
    vi.mocked(useLegalVersions).mockReturnValue(
      missing as unknown as ReturnType<typeof useLegalVersions>,
    );
    openSignUp('/join/GOOD');
    return {
      refetch,
      arrive: () => ready && vi.mocked(useLegalVersions).mockImplementation(ready),
    };
  }

  it('shows that it is working, then joins by itself, once, with the newest answers', async () => {
    const { arrive } = openWithoutLegalTexts(false);
    fillForm();
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    const working = await screen.findByRole('button', { name: 'Creating the account…' });
    expect(working).toBeDisabled();
    fireEvent.submit(screen.getByRole('form', { name: 'Join with email' }));
    expect(signUp).not.toHaveBeenCalled();
    // The texts arrive with the next drawing of the page, here because one more answer changes.
    arrive();
    fireEvent.change(screen.getByLabelText('Username'), { target: { value: 'newer.writer' } });
    expect(await screen.findByText(/Link sent to new.writer@example.com/)).toBeInTheDocument();
    expect(signUp).toHaveBeenCalledTimes(1);
    expect(vi.mocked(signUp).mock.calls[0]?.[1]).toMatchObject({ handle: 'newer.writer' });
  });

  it('loads the texts again after a failure and keeps what was typed', async () => {
    const { refetch } = openWithoutLegalTexts(true);
    fillForm();
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    await waitFor(() => expect(refetch).toHaveBeenCalledTimes(2));
    // Still failing: the button is back, the message stays and nothing was sent.
    expect(await screen.findByRole('button', { name: 'Join free' })).toBeEnabled();
    expect(screen.getByText(/Couldn’t load the Terms and Privacy notice/)).toBeInTheDocument();
    expect(screen.getByLabelText('Email')).toHaveValue('new.writer@example.com');
    expect(signUp).not.toHaveBeenCalled();
  });
});

describe('the date of birth (DOB-1)', () => {
  beforeEach(() => inviteAnswer('valid'));

  /** The flags once minors may join (adults_only off), with the date rules on or off. */
  function minorsFlags(areDateRulesOn: boolean) {
    vi.mocked(useFeatureFlags).mockReturnValue({
      isOn: (key: string) =>
        key === 'invite_only' || (areDateRulesOn && key === 'date_of_birth_rules'),
      isLoaded: true,
      hasFailed: false,
    });
  }

  it('asks for Day, Month and Year in one labelled group, the same for every age', () => {
    openSignUp('/join/GOOD');
    const group = screen.getByRole('group', { name: /Date of birth/ });
    expect(group).toContainElement(screen.getByLabelText('Day'));
    expect(group).toContainElement(screen.getByLabelText('Month'));
    expect(group).toContainElement(screen.getByLabelText('Year'));
    expect(screen.getByText('A false date closes the account.')).toBeInTheDocument();
  });

  it('explains why in the "i", linked to each part of the date', () => {
    openSignUp('/join/GOOD');
    expect(screen.getByLabelText('Day')).toHaveAccessibleDescription(
      'Used for the age rules: stories, messages and a parent’s consent. Other members never see it.',
    );
  });

  it('says beside the group when a part is missing, and sends nothing', async () => {
    openSignUp('/join/GOOD');
    fillForm();
    typeBirthDate('14', '', '1990');
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(await screen.findByText('Fill in day, month and year of birth.')).toBeInTheDocument();
    expect(screen.getByLabelText('Day')).toHaveAttribute('aria-invalid', 'true');
    expect(signUp).not.toHaveBeenCalled();
  });

  it('refuses 30 February beside the group, and sends nothing', async () => {
    openSignUp('/join/GOOD');
    fillForm();
    typeBirthDate('30', '2', '1990');
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(
      await screen.findByText(/That date doesn’t exist or is in the future/),
    ).toBeInTheDocument();
    expect(signUp).not.toHaveBeenCalled();
  });

  it('refuses an under-13, keeps nothing and sends nothing', async () => {
    openSignUp('/join/GOOD');
    fillForm();
    bornYearsAgo(10);
    expect(screen.getByRole('alert')).toHaveTextContent('Can’t create an account right now.');
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(
      await screen.findByText('Nothing typed was kept. Try again from age 13.'),
    ).toBeInTheDocument();
    expect(screen.queryByLabelText('Email')).not.toBeInTheDocument();
    expect(signUp).not.toHaveBeenCalled();
  });

  it('while the test is adults only, refuses a 17-year-old kindly and sends nothing', async () => {
    openSignUp('/join/GOOD');
    fillForm();
    bornYearsAgo(17);
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(await screen.findByText(/Adults only for now/)).toBeInTheDocument();
    expect(signUp).not.toHaveBeenCalled();
  });

  it('once minors may join, says a parent or guardian approves next below the consent age', () => {
    minorsFlags(false);
    openSignUp('/join/GOOD');
    fillForm();
    bornYearsAgo(14);
    expect(screen.getByText('Under 16: a parent or guardian approves next.')).toBeInTheDocument();
    bornYearsAgo(30);
    expect(
      screen.queryByText('Under 16: a parent or guardian approves next.'),
    ).not.toBeInTheDocument();
  });

  it('with the date rules on, closes joining from the UK until the age check is live', async () => {
    minorsFlags(true);
    connectionCountry('GB');
    openSignUp('/join/GOOD');
    await connectionCountryKnown();
    fillForm();
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(
      await screen.findByRole('heading', { name: 'Joining from the UK opens soon' }),
    ).toBeInTheDocument();
    expect(screen.getByText('Nothing typed was kept')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Read classics' })).toHaveAttribute(
      'href',
      '/classics',
    );
    expect(signUp).not.toHaveBeenCalled();
  });
});

describe('the country, from the connection only (AUD-2)', () => {
  beforeEach(() => inviteAnswer('valid'));

  it('asks no country: the form has no country or province field', () => {
    openSignUp('/join/GOOD');
    expect(screen.queryByLabelText('Country you live in')).not.toBeInTheDocument();
    expect(screen.queryByLabelText('Province or state')).not.toBeInTheDocument();
  });

  it('once minors may join, refuses a 14-year-old connecting from Australia by name and sends nothing', async () => {
    vi.mocked(useFeatureFlags).mockReturnValue({
      isOn: (key: string) => key === 'invite_only',
      isLoaded: true,
      hasFailed: false,
    });
    connectionCountry('AU');
    openSignUp('/join/GOOD');
    await connectionCountryKnown();
    fillForm();
    bornYearsAgo(15);
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(await screen.findByText(/isn’t open to under-16s in Australia yet/)).toBeInTheDocument();
    expect(signUp).not.toHaveBeenCalled();
  });

  it('refuses a 13-year-old connecting from a US state that can’t be read (REGION-1)', async () => {
    vi.mocked(useFeatureFlags).mockReturnValue({
      isOn: (key: string) => key === 'invite_only',
      isLoaded: true,
      hasFailed: false,
    });
    // The answer names the country and no region, so the strictest US ages apply.
    connectionCountry('US');
    openSignUp('/join/GOOD');
    await connectionCountryKnown();
    fillForm();
    bornYearsAgo(13);
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(await screen.findByText(/isn’t open to under-14s/)).toBeInTheDocument();
    expect(signUp).not.toHaveBeenCalled();
  });
});

describe('social sign-up (S1-E2-09)', () => {
  it('says the full date of birth is still asked, never a year alone', () => {
    // Robert, 12 Dec 2026: "We will still ask you to confirm your birthday", around the full date.
    vi.mocked(useFeatureFlags).mockReturnValue({
      isOn: (key: string) =>
        ['invite_only', 'adults_only', 'social_login', 'social_login_google'].includes(key),
      isLoaded: true,
      hasFailed: false,
    });
    inviteAnswer('valid');
    openSignUp('/join/GOOD');
    expect(screen.getByText('or join with')).toBeInTheDocument();
    expect(screen.getByText('You’ll still confirm the date of birth.')).toBeInTheDocument();
    expect(screen.queryByText(/year of birth/i)).not.toBeInTheDocument();
  });
});

describe('SignUpPage with the waiting list (WAITLIST-1)', () => {
  /** The flags with the waiting list on, as on staging from WAITLIST-1. */
  function waitlistFlags() {
    vi.mocked(useFeatureFlags).mockReturnValue({
      isOn: (key: string) => ['invite_only', 'adults_only', 'waitlist'].includes(key),
      isLoaded: true,
      hasFailed: false,
    });
  }

  /** Fills the form as fillForm() does (the news box stays its own choice). */
  function fillWaitlistForm() {
    fireEvent.change(screen.getByLabelText('Email'), {
      target: { value: 'new.writer@example.com' },
    });
    fireEvent.change(screen.getByLabelText('Username'), { target: { value: 'new.writer' } });
    fireEvent.change(screen.getByLabelText('Password'), { target: { value: 'a long passphrase' } });
    typeBirthDate('14', '3', '1990');
  }

  it('shows the form without a code, headed "Join the waiting list"', () => {
    waitlistFlags();
    openSignUp('/sign-up');
    expect(screen.getByRole('heading', { name: 'Join the waiting list' })).toBeInTheDocument();
    expect(
      screen.getByRole('radiogroup', { name: 'What do you want to do here?' }),
    ).toBeInTheDocument();
    expect(screen.queryByLabelText('Invitation code')).not.toBeInTheDocument();
  });

  it('says that we may ask the person to confirm their identity later (WAITLIST-2)', () => {
    waitlistFlags();
    openSignUp('/sign-up');
    expect(screen.getByText('We may ask to confirm identity later.')).toBeInTheDocument();
  });

  it('asks "write, read or both" before sending anything', async () => {
    waitlistFlags();
    openSignUp('/sign-up');
    fillWaitlistForm();
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    expect(await screen.findByText('Choose write, read or both.')).toBeInTheDocument();
    expect(signUp).not.toHaveBeenCalled();
  });

  it('sends the answer and the news opt-in, then says "You’re on the list"', async () => {
    waitlistFlags();
    openSignUp('/sign-up');
    fillWaitlistForm();
    fireEvent.click(screen.getByRole('radio', { name: 'Write' }));
    fireEvent.click(screen.getByRole('checkbox', { name: /app news now and then/ }));
    fireEvent.click(screen.getByRole('button', { name: 'Join free' }));
    await waitFor(() => expect(signUp).toHaveBeenCalled());
    expect(vi.mocked(signUp).mock.calls[0]?.[1]).toMatchObject({
      waitlistInterest: 'write',
      newsEmails: true,
    });
    expect(vi.mocked(signUp).mock.calls[0]?.[2]).toMatchObject({
      inviteCode: null,
      isWaitlistOn: true,
    });
    expect(await screen.findByRole('heading', { name: 'You’re on the list' })).toBeInTheDocument();
  });

  it('still takes a code in the address, which skips the queue', () => {
    waitlistFlags();
    openSignUp('/join/GOOD');
    expect(screen.getByRole('heading', { name: 'Join free' })).toBeInTheDocument();
    expect(screen.getByText(/Invitation accepted/)).toBeInTheDocument();
    expect(
      screen.queryByRole('radiogroup', { name: 'What do you want to do here?' }),
    ).not.toBeInTheDocument();
  });
});

describe('before the page knows whether joining is by invitation (S1-E2-37)', () => {
  /** The switches as they are before an answer: every switch answers with the caller's default. */
  function unansweredFlags(hasFailed: boolean) {
    vi.mocked(useFeatureFlags).mockReturnValue({
      isOn: (_key: string, safeDefault: boolean) => safeDefault,
      isLoaded: false,
      hasFailed,
    });
  }

  it('shows grey shapes while the answer is on its way, never the invitation words', () => {
    unansweredFlags(false);
    openSignUp('/sign-up');
    expect(screen.getByTestId('sign-up-placeholder')).toBeInTheDocument();
    expect(screen.queryByText('The test is by invitation')).not.toBeInTheDocument();
    expect(screen.queryByLabelText('Email')).not.toBeInTheDocument();
  });

  it('shows the form when the answer does not come', () => {
    unansweredFlags(true);
    openSignUp('/sign-up');
    expect(screen.getByLabelText('Email')).toBeInTheDocument();
    expect(screen.queryByText('The test is by invitation')).not.toBeInTheDocument();
  });

  it('shows the form after five seconds of silence', () => {
    vi.useFakeTimers();
    unansweredFlags(false);
    openSignUp('/sign-up');
    act(() => vi.advanceTimersByTime(inviteRuleWaitMilliseconds));
    expect(screen.getByLabelText('Email')).toBeInTheDocument();
    vi.useRealTimers();
  });
});

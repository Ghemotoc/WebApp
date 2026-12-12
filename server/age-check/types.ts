/**
 * What our server needs from an age check service: Didit's face age estimation (DIDIT-1), Yoti's
 * Age Verification API or the stand-in (story S1-E2-08, part 08a; ADR 0010).
 * Who uses it: server/age-check.ts. Who implements it: didit.ts, yoti.ts and stub.ts in this folder.
 */
import type { AgeCheckResult } from '../../src/schemas/ageCheck';

/** What a new session needs. */
export interface NewAgeCheckSession {
  /** The age line: 13 or 18. */
  threshold: number;
  /** The youngest a face may look in the person's country (13, or 16 in Australia), from
   * my_age_check(); Didit starts the matching workflow. Missing means 13. */
  faceMinimumAge?: number;
  /** A fresh random UUID, never stored, so it says nothing about the person (criterion 1). */
  referenceId: string;
  /** Where the service sends the person back: our /age-check/return page. */
  returnUrl: string;
  /** Where Yoti tells our server a session finished: /api/age-check/webhook (Didit's address is
   * set once on its console instead). */
  notificationUrl: string;
}

/** A created session: its ID and the page the person opens. */
export interface CreatedAgeCheckSession {
  sessionId: string;
  checkUrl: string;
}

/** One age check service. */
export interface AgeCheckService {
  /** Our SDK ID, which the app may know (criterion 1); empty for Didit and the stand-in. */
  sdkId: string;
  /** Creates a session; null when the service refused or couldn't be reached. */
  createSession: (session: NewAgeCheckSession) => Promise<CreatedAgeCheckSession | null>;
  /**
   * Checks a notification's signature and reads the session it names (criterion 4).
   *
   * @returns the session ID, or null for an unsigned or invalid notification
   */
  readNotification: (rawBody: string, headers: Headers) => Promise<string | null>;
  /**
   * Fetches the session's result from the service before anything is saved (criterion 4).
   *
   * @returns passed or failed with its method, or null while it isn't finished (or was cancelled
   *   or expired), so nothing is stored
   */
  fetchResult: (sessionId: string, rawBody: string) => Promise<AgeCheckResult | null>;
  /**
   * Deletes the session at the service once its result is stored, so the service keeps nothing
   * about the check (Didit only: Privacy notice 1.3 promises it; LEGAL, 12 Dec 2026). Services
   * without it keep their own retention.
   *
   * @returns true when the service deleted it (or had already), false when it couldn't be reached
   */
  forgetSession?: (sessionId: string) => Promise<boolean>;
}

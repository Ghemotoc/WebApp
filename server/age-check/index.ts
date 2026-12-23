/**
 * Picks the age check service (story S1-E2-08, part 08a; ADR 0010; DIDIT-1; docs/mocks.md):
 * - Didit's face age estimation when AGE_CHECK_SERVICE is "didit" and our Didit credentials are
 *   set (Robert, 11 Dec 2026: Didit, face only, in the UK, Australia and Brazil);
 * - Yoti's Age Verification API when YOTI is "real" and our Yoti credentials are set (kept for
 *   the record; nothing uses it since Didit replaced Yoti, Robert, 2 Dec 2026);
 * - the stand-in only when YOTI says "stub", which local development and the tests do;
 * - nothing otherwise: a setting that is missing or misspelt gives no service, and the start
 *   answers "unavailable", which the page shows as a plain message (SETTINGS-1, S1-E1-09).
 * Who calls it: functions/api/age-check/[[path]].ts and server/pages-functions-plugin.ts.
 */
import { realDidit } from './didit';
import { standInYoti } from './stub';
import type { AgeCheckService } from './types';
import { realYoti, type YotiCredentials } from './yoti';

/** Which service to use, as Cloudflare's settings say. */
export interface AgeCheckSettings extends Partial<YotiCredentials> {
  /** YOTI: "real" for Yoti, "stub" for the stand-in; anything else means no service. */
  mode: string | undefined;
  /** AGE_CHECK_SERVICE: "didit" for Didit. */
  service?: string | undefined;
  /** DIDIT_API_KEY (a secret). */
  diditApiKey?: string | undefined;
  /** DIDIT_WEBHOOK_SECRET (a secret): the webhook destination's signing secret. */
  diditWebhookSecret?: string | undefined;
  /** DIDIT_WORKFLOW_ID: the 13+ face-only workflow's stable workflow_id (the UK and Brazil). */
  diditWorkflowId?: string | undefined;
  /** DIDIT_WORKFLOW_ID_16: the 16+ face-only workflow's stable workflow_id (Australia). */
  diditWorkflowIdSixteen?: string | undefined;
}

/**
 * Whether these settings ask for the stand-in. It has to be asked for by name, so a setting that
 * goes missing closes the check instead of swapping it for the practice one (SETTINGS-1).
 *
 * @returns true only when YOTI is "stub" and AGE_CHECK_SERVICE is empty
 */
export function usesStandIn(settings: AgeCheckSettings): boolean {
  return !settings.service && settings.mode === 'stub';
}

/**
 * Makes the Didit service.
 *
 * @returns the service, or null without every credential
 */
function diditService(settings: AgeCheckSettings): AgeCheckService | null {
  const { diditApiKey, diditWebhookSecret, diditWorkflowId, diditWorkflowIdSixteen } = settings;
  // Both workflows are needed: without the 16+ one an Australian couldn't be checked at all.
  if (!diditApiKey || !diditWebhookSecret || !diditWorkflowId || !diditWorkflowIdSixteen)
    return null;
  return realDidit({
    apiKey: diditApiKey,
    webhookSecret: diditWebhookSecret,
    workflowId: diditWorkflowId,
    workflowIdSixteen: diditWorkflowIdSixteen,
  });
}

/**
 * Makes the service for one request.
 *
 * @param settings - AGE_CHECK_SERVICE and the DIDIT_* values, or YOTI and the YOTI_* values
 * @param origin - our own address, for the stand-in's page
 * @returns the service, or null when no service is named, its name isn't one we know or a
 *   credential is missing (the server answers "unavailable")
 */
export function ageCheckService(
  settings: AgeCheckSettings,
  origin: string,
): AgeCheckService | null {
  if (settings.service === 'didit') return diditService(settings);
  if (usesStandIn(settings)) return standInYoti(origin);
  // A service name we don't know, or none at all: no check can start.
  if (settings.service || settings.mode !== 'real') return null;
  if (!settings.apiKey || !settings.sdkId || !settings.notificationPublicKey) return null;
  return realYoti({
    apiKey: settings.apiKey,
    sdkId: settings.sdkId,
    notificationPublicKey: settings.notificationPublicKey,
  });
}

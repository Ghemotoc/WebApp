/**
 * Picks the age check service (story S1-E2-08, part 08a; ADR 0010; DIDIT-1; docs/mocks.md):
 * - Didit's face age estimation when AGE_CHECK_SERVICE is "didit" and our Didit credentials are
 *   set (Robert, 11 Dec 2026: Didit, face only, in the UK, Australia and Brazil);
 * - Yoti's Age Verification API when YOTI is "real" and our Yoti credentials are set (kept for
 *   the record; nothing uses it since Didit replaced Yoti, Robert, 2 Dec 2026);
 * - the stand-in otherwise.
 * Who calls it: functions/api/age-check/[[path]].ts and server/pages-functions-plugin.ts.
 */
import { realDidit } from './didit';
import { standInYoti } from './stub';
import type { AgeCheckService } from './types';
import { realYoti, type YotiCredentials } from './yoti';

/** Which service to use, as Cloudflare's settings say. */
export interface AgeCheckSettings extends Partial<YotiCredentials> {
  /** YOTI: "real" for Yoti; anything else is the stand-in unless service says "didit". */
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
 * Whether these settings use the stand-in.
 *
 * @returns true unless AGE_CHECK_SERVICE is "didit" or YOTI is "real"
 */
export function usesStandIn(settings: AgeCheckSettings): boolean {
  return settings.service !== 'didit' && settings.mode !== 'real';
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
 * @returns the service, or null in a real mode without every credential (the server answers
 *   "unavailable")
 */
export function ageCheckService(
  settings: AgeCheckSettings,
  origin: string,
): AgeCheckService | null {
  if (settings.service === 'didit') return diditService(settings);
  if (usesStandIn(settings)) return standInYoti(origin);
  if (!settings.apiKey || !settings.sdkId || !settings.notificationPublicKey) return null;
  return realYoti({
    apiKey: settings.apiKey,
    sdkId: settings.sdkId,
    notificationPublicKey: settings.notificationPublicKey,
  });
}

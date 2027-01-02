/**
 * Cloudflare Pages Function at /api/push-notifications: sends the phone notifications that are due
 * (story S1-E16-42a). The logic lives in server/push-notifications.ts.
 *
 * Set by hand in Cloudflare → Workers & Pages → the Pages project → Settings → Variables and
 * Secrets, before the flag phone_notifications goes on:
 * - EMAIL_WORKER_KEY: already set for the emails;
 * - APNS_KEY (the .p8 file), APNS_KEY_ID, APNS_TEAM_ID, APNS_TOPIC (the app's bundle ID);
 *   APNS_HOST only to use Apple's sandbox;
 * - FCM_SERVICE_ACCOUNT: the JSON of the Google service account, with Analytics off;
 * - VITE_SUPABASE_URL, VITE_SUPABASE_ANON_KEY and the brand names, as for the emails.
 * In the database Vault: push_worker_url (this address). Without it pg_cron never calls.
 */
import { brandDefaults } from '../../src/config/brand';
import { appleSender } from '../../server/push-notifications/apns';
import { androidSender, type GoogleAccount } from '../../server/push-notifications/fcm';
import { handlePushNotifications } from '../../server/push-notifications';
import { overridesFromDatabase } from '../../server/send-email';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: {
    EMAIL_WORKER_KEY?: string;
    APNS_KEY?: string;
    APNS_KEY_ID?: string;
    APNS_TEAM_ID?: string;
    APNS_TOPIC?: string;
    APNS_HOST?: string;
    FCM_SERVICE_ACCOUNT?: string;
    VITE_SUPABASE_URL?: string;
    VITE_SUPABASE_ANON_KEY?: string;
    VITE_BRAND_NAME?: string;
    VITE_BRAND_COMPANY_NAME?: string;
    VITE_BRAND_SUPPORT_EMAIL?: string;
  };
}

/** Apple's sender, or nothing while a key is missing. */
function appleFrom(env: PagesContext['env']) {
  const { APNS_KEY, APNS_KEY_ID, APNS_TEAM_ID, APNS_TOPIC, APNS_HOST } = env;
  if (!APNS_KEY || !APNS_KEY_ID || !APNS_TEAM_ID || !APNS_TOPIC) return undefined;
  return appleSender({
    key: APNS_KEY,
    keyId: APNS_KEY_ID,
    teamId: APNS_TEAM_ID,
    topic: APNS_TOPIC,
    host: APNS_HOST,
  });
}

/** Google's sender, or nothing while the account is missing or not JSON. */
function androidFrom(env: PagesContext['env']) {
  try {
    const account = JSON.parse(env.FCM_SERVICE_ACCOUNT ?? '') as GoogleAccount;
    return androidSender(account);
  } catch {
    return undefined;
  }
}

/**
 * Answers POST /api/push-notifications.
 *
 * @param context - Cloudflare's request context
 * @returns { sent, failed } as JSON, or an error status (see handlePushNotifications)
 */
export const onRequestPost = (context: PagesContext): Promise<Response> => {
  const { env } = context;
  const supabaseUrl = env.VITE_SUPABASE_URL ?? '';
  const anonKey = env.VITE_SUPABASE_ANON_KEY ?? '';
  return handlePushNotifications(context.request, {
    supabaseUrl,
    anonKey,
    workerKey: env.EMAIL_WORKER_KEY,
    sendToApple: appleFrom(env),
    sendToAndroid: androidFrom(env),
    productName: env.VITE_BRAND_NAME ?? brandDefaults.productName,
    companyName: env.VITE_BRAND_COMPANY_NAME ?? brandDefaults.companyName,
    supportEmail: env.VITE_BRAND_SUPPORT_EMAIL ?? brandDefaults.supportEmail,
    readOverrides: overridesFromDatabase(supabaseUrl, anonKey),
  });
};

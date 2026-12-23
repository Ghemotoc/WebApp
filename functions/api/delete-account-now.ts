/**
 * Cloudflare Pages Function at /api/delete-account-now: Delete now and the email that confirms it
 * (story S1-E13-16).
 *
 * The logic lives in server/delete-account-now.ts, shared with local development and the tests; this
 * file hands it what only Cloudflare has (Workers & Pages → the Pages project → Settings → Variables
 * and Secrets), all of it set already for other functions:
 * - BREVO_API_KEY: the email. Without it the account is still deleted and the page says that no
 *   email left;
 * - VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY: the database, as the front end reads it;
 * - VITE_BRAND_NAME, VITE_BRAND_COMPANY_NAME and VITE_BRAND_SUPPORT_EMAIL (today's values when unset).
 * There is no service key here.
 */
import { sendWithBrevo } from '../../server/contact';
import { handleDeleteAccountNow } from '../../server/delete-account-now';
import { overridesFromDatabase } from '../../server/send-email';
import { brandDefaults } from '../../src/config/brand';

/** What Cloudflare passes to a Pages Function; only these parts are used. */
interface PagesContext {
  request: Request;
  env: {
    BREVO_API_KEY?: string;
    VITE_SUPABASE_URL?: string;
    VITE_SUPABASE_ANON_KEY?: string;
    VITE_BRAND_NAME?: string;
    VITE_BRAND_COMPANY_NAME?: string;
    VITE_BRAND_SUPPORT_EMAIL?: string;
  };
}

/**
 * Answers POST /api/delete-account-now.
 *
 * @param context - Cloudflare's request context
 * @returns what handleDeleteAccountNow() answers
 */
export const onRequest = (context: PagesContext): Promise<Response> => {
  const { env } = context;
  const apiKey = env.BREVO_API_KEY ?? '';
  const productName = env.VITE_BRAND_NAME ?? brandDefaults.productName;
  const supabaseUrl = env.VITE_SUPABASE_URL ?? '';
  const anonKey = env.VITE_SUPABASE_ANON_KEY ?? '';
  return handleDeleteAccountNow(context.request, {
    supabaseUrl,
    anonKey,
    sender: {
      name: productName,
      email: env.VITE_BRAND_SUPPORT_EMAIL ?? brandDefaults.supportEmail,
    },
    productName,
    companyName: env.VITE_BRAND_COMPANY_NAME ?? brandDefaults.companyName,
    sendEmail:
      apiKey === ''
        ? () => Promise.reject(new Error('BREVO_API_KEY is not set'))
        : sendWithBrevo(apiKey),
    readOverrides: overridesFromDatabase(supabaseUrl, anonKey),
  });
};

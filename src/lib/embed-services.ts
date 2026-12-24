/**
 * Which music and video services a writer may add from (story S1-E3-10; ADR 0008).
 *
 * The list stands apart from src/lib/embed-links.ts, which reads pasted links and builds player
 * addresses, because the chapter code of the first page load only needs to know whether a stored
 * service is on the list (speed, S1-E11-94).
 * Who uses it: src/lib/embed-links.ts, src/features/embeds/api/embeds.ts and
 * src/features/moderation/api/caseEmbed.ts, when they read a row from the database.
 */

/** The services a writer may add from (S1-E3-10 criterion 1). */
export const EMBED_SERVICES = ['youtube', 'vimeo', 'loom', 'spotify', 'apple_music'] as const;

/** One allowed service. */
export type EmbedService = (typeof EMBED_SERVICES)[number];

/**
 * Whether a stored value is one of the allowed services.
 *
 * @param value - a service name from the database
 * @returns true for youtube, vimeo, loom, spotify or apple_music
 */
export function isEmbedService(value: unknown): value is EmbedService {
  return typeof value === 'string' && (EMBED_SERVICES as readonly string[]).includes(value);
}

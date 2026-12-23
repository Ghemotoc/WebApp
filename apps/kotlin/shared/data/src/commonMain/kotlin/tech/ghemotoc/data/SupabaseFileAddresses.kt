/*
 * The supabase-kt side of signed file addresses (APPS-3c).
 * Who calls it: GhemotocBackend builds it for PictureRepository.
 * What it calls next: Supabase Storage, under the bucket's own access rules.
 */
package tech.ghemotoc.data

import io.github.jan.supabase.SupabaseClient
import io.github.jan.supabase.storage.storage
import kotlin.time.Duration

/** [FileAddresses] through the Supabase client. */
internal class SupabaseFileAddresses(private val client: SupabaseClient) : FileAddresses {
    override suspend fun signed(bucket: String, path: String, life: Duration): DataResult<String> =
        runCatchingData { client.storage.from(bucket).createSignedUrl(path, life) }
}

/*
 * The files of an account for tests (S1-E16-41): it keeps what is sent and remembers what goes.
 * Who calls it: OwnDataRepositoryTest and DataCopyRepositoryTest.
 * What it calls next: nothing.
 */
package tech.ghemotoc.data

/** @param problem what sending a copy is refused with, or null. */
class FakeAccountFiles(private val pictures: Map<String, ByteArray> = emptyMap(), private val problem: DataProblem? = null) : AccountFiles {
    val sent = mutableListOf<String>()
    val deleted = mutableListOf<String>()

    override suspend fun read(bucket: String, path: String): DataResult<ByteArray> =
        pictures["$bucket/$path"]?.let { DataResult.Success(it) } ?: DataResult.Failure(DataProblem.NotFound)

    override suspend fun sendCopy(name: String, bytes: ByteArray): DataResult<Unit> {
        if (problem != null) return DataResult.Failure(problem)
        sent += name
        return DataResult.Success(Unit)
    }

    override suspend fun deleteCopies(names: List<String>): DataResult<Unit> {
        deleted += names
        return DataResult.Success(Unit)
    }

    override suspend fun copyAddress(name: String, savedName: String): DataResult<String> =
        DataResult.Success("https://files.example/$name?download=$savedName")
}

/*
 * The messages typed and not sent yet, one for each chat (S1-E16-34): "a message being typed is never
 * lost", also when another chat is opened or the tablet is turned.
 * Who calls it: ChatViewModel, through MessageDraft.
 * What it calls next: nothing. The words stay in the app's memory: they are never written to the
 * device or sent anywhere, and they end with the app.
 */
package tech.ghemotoc.ui.inbox

/** The app's one keeper of unsent messages. */
internal val keptMessages = KeptMessages()

/** Unsent messages of one account at a time: the words of the account before go as soon as another one types. */
class KeptMessages {
    private var owner: String? = null
    private val texts = mutableMapOf<String, String>()

    /** What [account] typed to [handle]; "" for nothing, and null when nothing was kept for this account. */
    fun read(account: String?, handle: String): String? = if (account == owner) texts[handle].orEmpty() else null

    /** Keeps [text], or forgets the chat when it is empty. */
    fun keep(account: String?, handle: String, text: String) {
        if (account != owner) texts.clear()
        owner = account
        if (text.isEmpty()) texts.remove(handle) else texts[handle] = text
    }
}

/**
 * The unsent message of one chat.
 *
 * @param account who writes (SessionRepository.accountKey); asked each time, because it is known only
 *   a moment after the app starts.
 * @param handle the other person's username.
 */
class MessageDraft(private val kept: KeptMessages, private val account: () -> String?, private val handle: String) {
    /** The words, or null when nothing was kept for this account. */
    fun read(): String? = kept.read(account(), handle)

    /** Keeps [text] until it is sent. */
    fun keep(text: String) = kept.keep(account(), handle, text)
}

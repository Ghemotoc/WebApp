/*
 * Reads the state of a form that somebody types in (S1-E16-77).
 * Who calls it: pages whose text field shows words that a model keeps in a StateFlow.
 * What it calls next: the lifecycle library's own collector, on the main thread without a detour.
 */
package tech.ghemotoc.ui.state

import androidx.compose.runtime.Composable
import androidx.compose.runtime.State
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.StateFlow

/**
 * The newest state, in the same moment as the model changes it.
 *
 * The plain collector brings a typed letter back a little later. Until then the field is handed the
 * words from before that letter, and on iPhone the keyboard is told about a change that isn't one.
 *
 * @return the state to draw. It can't fail; a model that changes its state away from the main thread
 *   is read a little later, as with the plain collector.
 */
@Composable
fun <T> StateFlow<T>.collectTyped(): State<T> = collectAsStateWithLifecycle(context = Dispatchers.Main.immediate)

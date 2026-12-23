/*
 * The pattern shapes behind a cover's label, as SVG paths on a 100 x 160 canvas (APPS-HUB-1;
 * Kotlin port of the website's src/components/covers/coverArtwork.ts).
 * Who calls it: StoryCover.kt, which scales the paths to the cover.
 * What it calls next: nothing.
 *
 * Change coverArtwork.ts first, then here, so a pattern is the same on the website and in the apps.
 */
package tech.ghemotoc.ui.covers

/**
 * One pattern's shapes; an empty path draws nothing.
 *
 * @property strokeWidth in units of the 100 x 160 canvas.
 */
internal data class CoverArtwork(
    val fillPath: String = "",
    val strokePath: String = "",
    val strokeWidth: Float = 0f,
)

/** The canvas the paths are drawn on. */
internal const val ARTWORK_WIDTH = 100f
internal const val ARTWORK_HEIGHT = 160f

/** A shape placed on the canvas: its centre and its size. */
private class Spot(val x: Double, val y: Double, val size: Double)

/** Runs [draw] for [from], [from] + [step] and so on, while the value is under [end]. */
private fun steps(from: Double, end: Double, step: Double, draw: (Double) -> Unit) {
    var value = from
    while (value < end) {
        draw(value)
        value += step
    }
}

/** A circle: filled when closed into a fill path, an outline in a stroke path. */
private fun circle(x: Double, y: Double, radius: Double): String {
    val width = 2 * radius
    return "M${x - radius} ${y}a$radius $radius 0 1 0 $width 0a$radius $radius 0 1 0 ${-width} 0Z"
}

/** A four-point sparkle. */
private fun sparkle(spot: Spot): String {
    val (x, y, r) = Triple(spot.x, spot.y, spot.size)
    return "M$x ${y - r}Q$x $y ${x + r} ${y}Q$x $y $x ${y + r}Q$x $y ${x - r} ${y}Q$x $y $x ${y - r}Z"
}

/** A small heart outline. */
private fun heart(spot: Spot): String {
    val (x, y, s) = Triple(spot.x, spot.y, spot.size)
    return "M$x ${y + 0.9 * s}" +
        "C${x - 1.5 * s} ${y - 0.1 * s} ${x - 0.8 * s} ${y - 1.1 * s} $x ${y - 0.3 * s}" +
        "C${x + 0.8 * s} ${y - 1.1 * s} ${x + 1.5 * s} ${y - 0.1 * s} $x ${y + 0.9 * s}Z"
}

/** Diagonal stripes every 18 units. */
private fun stripes(): CoverArtwork {
    val path = buildString { steps(-160.0, 100.1, 18.0) { append("M$it 0L${it + 160} 160") } }
    return CoverArtwork(strokePath = path, strokeWidth = 6f)
}

/** Polka dots in offset rows every 16 units. */
private fun dots(): CoverArtwork {
    var isOddRow = false
    val path = buildString {
        steps(8.0, 164.0, 16.0) { y ->
            steps(if (isOddRow) 16.0 else 6.0, 104.0, 20.0) { x -> append(circle(x, y, 3.4)) }
            isOddRow = !isOddRow
        }
    }
    return CoverArtwork(fillPath = path)
}

/** A line every [across] units and every [down] units, starting at [start]. */
private fun grid(start: Double, across: Double, down: Double, strokeWidth: Float): CoverArtwork {
    val path = buildString {
        steps(start, 100.0, across) { append("M$it 0V160") }
        steps(start, 160.0, down) { append("M0 ${it}H100") }
    }
    return CoverArtwork(strokePath = path, strokeWidth = strokeWidth)
}

/**
 * Waves: one line every [spacing] units.
 *
 * @param half the width of half a wave; [height] how far its curve reaches.
 */
private fun waves(first: Double, spacing: Double, half: Double, height: Double, strokeWidth: Float): CoverArtwork {
    val path = buildString {
        steps(first, 160 + spacing, spacing) { y ->
            append("M${-half} ${y}Q${-half / 2} ${y - height} 0 $y")
            steps(half, 100 + half + 0.1, half) { x -> append("T$x $y") }
        }
    }
    return CoverArtwork(strokePath = path, strokeWidth = strokeWidth)
}

/** Sparkles and small stars, kept to the top two thirds so the foot stays calm. */
private fun starry(): CoverArtwork {
    val sparkles = listOf(
        Spot(22.0, 22.0, 8.0), Spot(72.0, 14.0, 5.0), Spot(86.0, 44.0, 9.0), Spot(46.0, 40.0, 4.0),
        Spot(14.0, 62.0, 4.0), Spot(64.0, 72.0, 6.0), Spot(90.0, 92.0, 3.5), Spot(36.0, 96.0, 3.0),
    )
    val stars = listOf(
        Spot(10.0, 10.0, 1.0), Spot(54.0, 8.0, 1.2), Spot(34.0, 64.0, 1.0), Spot(80.0, 64.0, 1.1),
        Spot(8.0, 100.0, 0.9), Spot(94.0, 120.0, 1.0), Spot(58.0, 108.0, 1.0),
    )
    val path = sparkles.joinToString("") { sparkle(it) } + stars.joinToString("") { circle(it.x, it.y, it.size) }
    return CoverArtwork(fillPath = path)
}

/** Hearts and sparkles as fine outlines. */
private fun heartsAndSparkles(): CoverArtwork {
    val hearts = listOf(
        Spot(20.0, 24.0, 7.0), Spot(76.0, 44.0, 6.0), Spot(32.0, 78.0, 5.0), Spot(88.0, 92.0, 4.0),
    )
    val sparkles = listOf(
        Spot(60.0, 18.0, 7.0), Spot(14.0, 54.0, 5.0), Spot(62.0, 70.0, 6.0),
        Spot(90.0, 16.0, 4.0), Spot(50.0, 100.0, 3.5),
    )
    val path = hearts.joinToString("") { heart(it) } + sparkles.joinToString("") { sparkle(it) }
    return CoverArtwork(strokePath = path, strokeWidth = 1.6f)
}

/** Circles around one point: arches from below the foot, or rings from the top left. */
private fun circlesFrom(x: Double, y: Double, first: Double, spacing: Double, strokeWidth: Float): CoverArtwork {
    val path = buildString { steps(first, 200.1, spacing) { append(circle(x, y, it)) } }
    return CoverArtwork(strokePath = path, strokeWidth = strokeWidth)
}

/** Big dots on a straight grid. */
private fun blushDots(): CoverArtwork {
    val path = buildString {
        steps(8.5, 164.0, 17.0) { y -> steps(8.0, 104.0, 16.0) { x -> append(circle(x, y, 3.6)) } }
    }
    return CoverArtwork(fillPath = path)
}

/** Flat lines every 11.2 units. */
private fun skyLines(): CoverArtwork {
    val path = buildString { steps(1.6, 162.0, 11.2) { append("M0 ${it}H100") } }
    return CoverArtwork(strokePath = path, strokeWidth = 3.2f)
}

/** The shapes of one pattern. */
internal fun artworkFor(pattern: CoverPattern): CoverArtwork = when (pattern) {
    CoverPattern.STRIPES -> stripes()
    CoverPattern.DOTS -> dots()
    CoverPattern.GRID -> grid(start = 10.0, across = 10.0, down = 10.0, strokeWidth = 1.2f)
    CoverPattern.WAVES -> waves(first = 10.0, spacing = 16.0, half = 10.0, height = 8.0, strokeWidth = 2.4f)
    CoverPattern.STARRY -> starry()
    CoverPattern.SPARKLES -> heartsAndSparkles()
    CoverPattern.TWO_TONE -> CoverArtwork(fillPath = "M0 98H100V160H0Z")
    CoverPattern.ARCHES -> circlesFrom(x = 50.0, y = 192.0, first = 10.0, spacing = 14.0, strokeWidth = 5f)
    CoverPattern.RINGS -> circlesFrom(x = 30.0, y = 48.0, first = 6.0, spacing = 12.0, strokeWidth = 4.5f)
    CoverPattern.FOREST_WAVES -> waves(first = 6.0, spacing = 22.0, half = 20.0, height = 10.0, strokeWidth = 6f)
    CoverPattern.BLUSH_DOTS -> blushDots()
    CoverPattern.SKY_LINES -> skyLines()
    CoverPattern.GOLD_GRID -> grid(start = 1.0, across = 20.0, down = 21.33, strokeWidth = 2f)
}

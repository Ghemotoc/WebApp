# What R8 must keep in the Google Play build of the Android app (APPS-ANDROID-5).
# Who reads it: androidApp/build.gradle.kts, release build type, next to Android's own
# proguard-android-optimize.txt.
#
# Most libraries the app uses ship their own keep rules inside their packages (Compose,
# navigation, kotlinx.serialization, the Compose resources library), so R8 picks those up by
# itself and this file stays short. Add a rule here only when a release build breaks at run
# time on something R8 removed, with a comment saying which screen needed it and why.

# Keep the line numbers in crash reports readable, while hiding the source file names.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# The generated database and API types (APPS-2a, APPS-2d) are read and written as JSON through
# their generated serializers. kotlinx.serialization's own rules keep those serializers; this
# keeps the classes' companion objects that hold them, for the types reached only by reflection.
-keepclassmembers @kotlinx.serialization.Serializable class tech.ghemotoc.** {
    *** Companion;
    kotlinx.serialization.KSerializer serializer(...);
}

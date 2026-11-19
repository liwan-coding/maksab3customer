# App-specific R8 rules. Flutter and most plugins ship their own consumer
# rules; add keeps here only for classes R8 strips that are reached by
# reflection (symptom: release-only ClassNotFoundException / crash on start).

# Flutter deferred components reference Play Core, which this app doesn't ship.
-dontwarn com.google.android.play.core.**

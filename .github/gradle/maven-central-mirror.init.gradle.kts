// Flutter's included build (flutter_tools/gradle) declares no plugin repositories, so Gradle sends
// its Kotlin plugin downloads to the Plugin Portal, which redirects them to Maven Central: out of
// reach of the settings.xml mirror, and rate-limited (HTTP 429) on shared runners.
val mavenCentralMirror = "https://maven-central.storage-download.googleapis.com/maven2/"

settingsEvaluated {
    val repositories = pluginManagement.repositories
    if (repositories.isEmpty()) {
        repositories.maven { url = uri(mavenCentralMirror) }
        repositories.gradlePluginPortal()
    }
}

// Homestand Live for Android phones and tablets (Google TV comes later).
// Open this folder (android/) in Android Studio, or build from the command
// line with Gradle 8.11+: `gradle assembleDebug testDebugUnitTest`.
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "HomestandLive"
include(":app")

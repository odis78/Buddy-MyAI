package app.buddy.assistant;

/** Single source of the app version; read by build.sh and app/build.gradle.kts. */
final class BuildInfo {
    static final String VERSION = "2.3.26-JITI";
    static final int VERSION_CODE = 226;

    private BuildInfo() {
    }
}

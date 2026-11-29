package app.buddy.assistant;

/** Startup ordering rules that keep the main ChatGPT tunnel from restarting during first-run setup. */
final class RuntimeStartupPolicy {
    private RuntimeStartupPolicy() { }

    static boolean deferMainUntilReaReady(boolean reaEnabled, boolean reaRuntimeReady) {
        return reaEnabled && !reaRuntimeReady;
    }
}

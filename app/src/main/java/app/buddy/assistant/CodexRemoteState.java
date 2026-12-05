package app.buddy.assistant;

/** Separates local app-server readiness from an established Codex Remote Control connection. */
final class CodexRemoteState {
    private CodexRemoteState() { }

    static CodexRemote.State onLocalReady(CodexRemote.State current) {
        if (current == CodexRemote.State.CONNECTED) return CodexRemote.State.CONNECTED;
        return CodexRemote.State.LOCAL_READY;
    }

    static CodexRemote.State onRemoteStatus(CodexRemote.State current, String status) {
        if (status == null) return current;
        if (status.contains("next_status=Connected")) return CodexRemote.State.CONNECTED;
        if (status.contains("next_status=Disconnected") && current == CodexRemote.State.CONNECTED) return CodexRemote.State.LOCAL_READY;
        return current;
    }

    static boolean canPair(CodexRemote.State state) {
        return state == CodexRemote.State.LOCAL_READY || state == CodexRemote.State.CONNECTED;
    }
}

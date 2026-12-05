package app.buddy.assistant;

/** Separates local app-server readiness from an established Codex Remote Control connection. */
final class CodexRemoteState {
    enum State { OFF, STARTING, LOCAL_READY, CONNECTED, ERROR }

    private CodexRemoteState() { }

    static State onLocalReady(State current) {
        if (current == State.CONNECTED) return State.CONNECTED;
        return State.LOCAL_READY;
    }

    static State onRemoteStatus(State current, String status) {
        if (status == null) return current;
        if (status.contains("next_status=Connected")) return State.CONNECTED;
        if (status.contains("next_status=Disconnected") && current == State.CONNECTED) return State.LOCAL_READY;
        return current;
    }

    static boolean canPair(State state) {
        return state == State.LOCAL_READY || state == State.CONNECTED;
    }
}

package app.buddy.assistant;

import org.junit.Test;
import static org.junit.Assert.*;

public class CodexRemoteStateTest {
    @Test public void localReadyDoesNotClaimRemoteConnection() {
        assertEquals(CodexRemoteState.State.LOCAL_READY,
                CodexRemoteState.onLocalReady(CodexRemoteState.State.STARTING));
        assertNotEquals(CodexRemoteState.State.CONNECTED,
                CodexRemoteState.onLocalReady(CodexRemoteState.State.STARTING));
    }

    @Test public void pairingIsAvailableWhenLocalServerIsReady() {
        assertTrue(CodexRemoteState.canPair(CodexRemoteState.State.LOCAL_READY));
        assertTrue(CodexRemoteState.canPair(CodexRemoteState.State.CONNECTED));
        assertFalse(CodexRemoteState.canPair(CodexRemoteState.State.STARTING));
        assertFalse(CodexRemoteState.canPair(CodexRemoteState.State.ERROR));
    }

    @Test public void connectionEventsAreDistinctAndRecoverToLocalReady() {
        CodexRemoteState.State state = CodexRemoteState.onLocalReady(CodexRemoteState.State.STARTING);
        state = CodexRemoteState.onRemoteStatus(state, "remote control handle status changed next_status=Connected");
        assertEquals(CodexRemoteState.State.CONNECTED, state);
        state = CodexRemoteState.onRemoteStatus(state, "remote control handle status changed next_status=Disconnected");
        assertEquals(CodexRemoteState.State.LOCAL_READY, state);
        assertTrue(CodexRemoteState.canPair(state));
    }

    @Test public void localReadyDoesNotDowngradeConnectedState() {
        assertEquals(CodexRemoteState.State.CONNECTED,
                CodexRemoteState.onLocalReady(CodexRemoteState.State.CONNECTED));
    }
}

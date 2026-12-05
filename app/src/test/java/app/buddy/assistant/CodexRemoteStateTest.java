package app.buddy.assistant;

import org.junit.Test;
import static org.junit.Assert.*;

public class CodexRemoteStateTest {
    @Test public void localReadyDoesNotClaimRemoteConnection() {
        assertEquals(CodexRemote.State.LOCAL_READY,
                CodexRemoteState.onLocalReady(CodexRemote.State.STARTING));
        assertNotEquals(CodexRemote.State.CONNECTED,
                CodexRemoteState.onLocalReady(CodexRemote.State.STARTING));
    }

    @Test public void pairingIsAvailableWhenLocalServerIsReady() {
        assertTrue(CodexRemoteState.canPair(CodexRemote.State.LOCAL_READY));
        assertTrue(CodexRemoteState.canPair(CodexRemote.State.CONNECTED));
        assertFalse(CodexRemoteState.canPair(CodexRemote.State.STARTING));
        assertFalse(CodexRemoteState.canPair(CodexRemote.State.ERROR));
    }

    @Test public void connectionEventsAreDistinctAndRecoverToLocalReady() {
        CodexRemote.State state = CodexRemoteState.onLocalReady(CodexRemote.State.STARTING);
        state = CodexRemoteState.onRemoteStatus(state, "remote control handle status changed next_status=Connected");
        assertEquals(CodexRemote.State.CONNECTED, state);
        state = CodexRemoteState.onRemoteStatus(state, "remote control handle status changed next_status=Disconnected");
        assertEquals(CodexRemote.State.LOCAL_READY, state);
        assertTrue(CodexRemoteState.canPair(state));
    }

    @Test public void localReadyDoesNotDowngradeConnectedState() {
        assertEquals(CodexRemote.State.CONNECTED,
                CodexRemoteState.onLocalReady(CodexRemote.State.CONNECTED));
    }
}

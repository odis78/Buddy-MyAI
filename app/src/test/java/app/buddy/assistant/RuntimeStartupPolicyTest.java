package app.buddy.assistant;

import org.junit.Test;
import static org.junit.Assert.*;

public class RuntimeStartupPolicyTest {
    @Test public void defersMainTunnelWhileEnabledReaRuntimeIsNotReady() {
        assertTrue(RuntimeStartupPolicy.deferMainUntilReaReady(true, false));
    }

    @Test public void startsMainTunnelWhenReaIsReady() {
        assertFalse(RuntimeStartupPolicy.deferMainUntilReaReady(true, true));
    }

    @Test public void doesNotBlockMainTunnelWhenReaIsDisabled() {
        assertFalse(RuntimeStartupPolicy.deferMainUntilReaReady(false, false));
    }
}

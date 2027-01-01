package studio.proximac.cprstate;

import java.util.Map;

/** Standalone check for the recorder's on-disk state encoding. */
public final class CodecCheck {
    public static void main(String[] args) throws Exception {
        var state = Map.of("type", "SHEEP", "color", "RED", "sheared", "true");
        String token = RecorderStates.encode(state);
        if (!token.startsWith("CPR1_") || !RecorderStates.decode(token).equals(state)) {
            throw new AssertionError("State round trip failed");
        }
        try {
            RecorderStates.decode(token + "AA");
            throw new AssertionError("Trailing bytes accepted");
        }
        catch (IllegalArgumentException | java.io.IOException expected) {
            // Invalid input is rejected.
        }
    }
}

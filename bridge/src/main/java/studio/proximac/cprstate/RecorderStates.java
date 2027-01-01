package studio.proximac.cprstate;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.DataInputStream;
import java.io.DataOutputStream;
import java.io.IOException;
import java.util.Base64;
import java.util.Map;
import java.util.TreeMap;
import java.util.UUID;
import org.bukkit.Bukkit;
import org.bukkit.DyeColor;
import org.bukkit.command.Command;
import org.bukkit.command.CommandSender;
import org.bukkit.entity.Entity;
import org.bukkit.entity.Player;
import org.bukkit.Material;
import org.bukkit.entity.*;
import org.bukkit.inventory.EquipmentSlot;
import org.bukkit.inventory.ItemStack;
import org.bukkit.plugin.java.JavaPlugin;

public final class RecorderStates extends JavaPlugin {
    private static final String PREFIX = "CPR1_";

    @Override
    public boolean onCommand(CommandSender sender, Command command, String label, String[] args) {
        // Denizen calls this command as the server. Never accept player input here.
        if (sender instanceof Player) {
            sender.sendMessage("This command is for the server.");
            return true;
        }
        try {
            if (args.length == 1 && args[0].equalsIgnoreCase("version")) {
                sender.sendMessage("CPRB1");
                return true;
            }
            if (args.length < 2) {
                sender.sendMessage("CPRERROR usage");
                return true;
            }
            Entity entity = Bukkit.getEntity(UUID.fromString(args[1]));
            if (entity == null || !entity.isValid() || entity.isDead()) {
                sender.sendMessage("CPRERROR entity");
                return true;
            }
            if (args[0].equalsIgnoreCase("read") && args.length == 2) {
                sender.sendMessage(encode(read(entity)));
            }
            else if (args[0].equalsIgnoreCase("apply") && args.length == 3) {
                Map<String, String> state = decode(args[2]);
                if (!entity.getType().name().equals(state.get("type"))) {
                    throw new IllegalArgumentException("type");
                }
                apply(entity, state);
                sender.sendMessage("CPROK");
            }
            else {
                sender.sendMessage("CPRERROR usage");
            }
        }
        catch (RuntimeException | IOException ex) {
            sender.sendMessage("CPRERROR invalid-state");
            getLogger().warning("State command failed: " + ex.getMessage());
        }
        return true;
    }

    static String encode(Map<String, String> state) throws IOException {
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        try (DataOutputStream out = new DataOutputStream(bytes)) {
            out.writeInt(state.size());
            for (var entry : new TreeMap<>(state).entrySet()) {
                out.writeUTF(entry.getKey());
                out.writeUTF(entry.getValue());
            }
        }
        return PREFIX + Base64.getUrlEncoder().withoutPadding().encodeToString(bytes.toByteArray());
    }

    static Map<String, String> decode(String token) throws IOException {
        if (!token.startsWith(PREFIX) || token.length() > 200000) {
            throw new IllegalArgumentException("token");
        }
        byte[] bytes = Base64.getUrlDecoder().decode(token.substring(PREFIX.length()));
        try (DataInputStream in = new DataInputStream(new ByteArrayInputStream(bytes))) {
            int count = in.readInt();
            if (count < 1 || count > 64) {
                throw new IllegalArgumentException("field count");
            }
            Map<String, String> state = new TreeMap<>();
            for (int i = 0; i < count; i++) {
                if (state.put(in.readUTF(), in.readUTF()) != null) {
                    throw new IllegalArgumentException("duplicate field");
                }
            }
            if (in.available() != 0) {
                throw new IllegalArgumentException("trailing data");
            }
            return state;
        }
    }

    private static void put(Map<String, String> state, String key, Object value) {
        state.put(key, String.valueOf(value));
    }

    private static boolean bool(Map<String, String> state, String key) {
        String value = state.get(key);
        if (!"true".equals(value) && !"false".equals(value)) {
            throw new IllegalArgumentException(key);
        }
        return Boolean.parseBoolean(value);
    }

    static Map<String, String> read(Entity entity) {
        Map<String, String> state = new TreeMap<>();
        put(state, "type", entity.getType().name());
        if (entity instanceof Sheep sheep) {
            put(state, "color", sheep.getColor().name());
            put(state, "sheared", sheep.isSheared());
        }
        else if (entity instanceof Horse horse) {
            put(state, "color", horse.getColor().name());
            put(state, "style", horse.getStyle().name());
            put(state, "saddle", horse.getInventory().getSaddle() != null);
            put(state, "rearing", horse.isRearing());
            put(state, "eating", horse.isEating());
        }
        else if (entity instanceof Parrot parrot) {
            put(state, "color", parrot.getVariant().name());
            put(state, "sitting", parrot.isSitting());
        }
        else if (entity instanceof Panda panda) {
            put(state, "sitting", panda.isSitting());
            put(state, "rolling", panda.isRolling());
            put(state, "sneezing", panda.isSneezing());
            put(state, "on_back", panda.isOnBack());
            put(state, "eating", panda.isEating());
        }
        else if (entity instanceof Bee bee) {
            put(state, "anger", bee.getAnger());
            put(state, "stung", bee.hasStung());
            put(state, "nectar", bee.hasNectar());
        }
        else {
            throw new IllegalArgumentException("unsupported entity");
        }
        return state;
    }

    static void apply(Entity entity, Map<String, String> state) {
        if (entity instanceof Sheep sheep) {
            DyeColor color = DyeColor.valueOf(state.get("color"));
            boolean sheared = bool(state, "sheared");
            sheep.setColor(color);
            sheep.setSheared(sheared);
        }
        else if (entity instanceof Horse horse) {
            Horse.Color color = Horse.Color.valueOf(state.get("color"));
            Horse.Style style = Horse.Style.valueOf(state.get("style"));
            boolean saddle = bool(state, "saddle"), rearing = bool(state, "rearing"), eating = bool(state, "eating");
            horse.setColor(color);
            horse.setStyle(style);
            if ((horse.getInventory().getSaddle() != null) != saddle) {
                horse.getInventory().setSaddle(saddle ? new ItemStack(Material.SADDLE) : null);
            }
            if (horse.isRearing() != rearing) horse.setRearing(rearing);
            if (horse.isEating() != eating) horse.setEating(eating);
        }
        else if (entity instanceof Parrot parrot) {
            Parrot.Variant color = Parrot.Variant.valueOf(state.get("color"));
            boolean sitting = bool(state, "sitting");
            parrot.setVariant(color);
            if (parrot.isSitting() != sitting) parrot.setSitting(sitting);
        }
        else if (entity instanceof Panda panda) {
            boolean sitting = bool(state, "sitting"), rolling = bool(state, "rolling");
            boolean sneezing = bool(state, "sneezing"), back = bool(state, "on_back"), eating = bool(state, "eating");
            if (panda.isSitting() != sitting) panda.setSitting(sitting);
            if (panda.isRolling() != rolling) panda.setRolling(rolling);
            if (panda.isSneezing() != sneezing) panda.setSneezing(sneezing);
            if (panda.isOnBack() != back) panda.setOnBack(back);
            if (panda.isEating() != eating) panda.setEating(eating);
        }
        else if (entity instanceof Bee bee) {
            int anger = Integer.parseInt(state.get("anger"));
            if (anger < 0 || anger > 1000000) throw new IllegalArgumentException("anger");
            boolean stung = bool(state, "stung"), nectar = bool(state, "nectar");
            bee.setAnger(anger);
            if (bee.hasStung() != stung) bee.setHasStung(stung);
            if (bee.hasNectar() != nectar) bee.setHasNectar(nectar);
        }
        else {
            throw new IllegalArgumentException("unsupported entity");
        }
    }
}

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

    private static String itemEncode(ItemStack item) {
        return item == null || item.getType().isAir() ? "-" : Base64.getEncoder().encodeToString(item.serializeAsBytes());
    }

    private static ItemStack itemDecode(String value) {
        return "-".equals(value) ? null : ItemStack.deserializeBytes(Base64.getDecoder().decode(value));
    }

    // Paper exposes swing playback through Bukkit, but not the current swing frame.
    // Read the Mojang-mapped fields when available and degrade to raised arms otherwise.
    private static boolean swingWarning;
    private static String swing(Zombie zombie) {
        try {
            Object handle = zombie.getClass().getMethod("getHandle").invoke(zombie);
            Class<?> type = handle.getClass();
            boolean swinging = type.getField("swinging").getBoolean(handle);
            int time = type.getField("swingTime").getInt(handle);
            Object hand = type.getField("swingingArm").get(handle);
            return swinging && time == 0 ? ("OFF_HAND".equals(String.valueOf(hand)) ? "OFF" : "MAIN") : "NONE";
        }
        catch (ReflectiveOperationException | RuntimeException ex) {
            if (!swingWarning) {
                swingWarning = true;
                Bukkit.getLogger().warning("Recorder cannot read zombie swing frames on this server build.");
            }
            return "NONE";
        }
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
        else if (entity instanceof Zombie zombie) {
            put(state, "baby", zombie.isBaby());
            put(state, "arms", zombie.isArmsRaised());
            put(state, "swing", swing(zombie));
            var equipment = zombie.getEquipment();
            if (equipment == null) throw new IllegalArgumentException("equipment");
            for (var slot : EquipmentSlot.values()) {
                if (slot == EquipmentSlot.HAND || slot == EquipmentSlot.OFF_HAND || slot == EquipmentSlot.FEET
                        || slot == EquipmentSlot.LEGS || slot == EquipmentSlot.CHEST || slot == EquipmentSlot.HEAD) {
                    put(state, "item_" + slot.name(), itemEncode(equipment.getItem(slot)));
                }
            }
        }
        else if (entity instanceof Fox fox) {
            put(state, "sitting", fox.isSitting());
            put(state, "crouching", fox.isCrouching());
            put(state, "sleeping", fox.isSleeping());
            put(state, "leaping", fox.isLeaping());
            put(state, "interested", fox.isInterested());
            put(state, "faceplanted", fox.isFaceplanted());
        }
        else if (entity instanceof PolarBear bear) {
            put(state, "standing", bear.isStanding());
        }
        else if (entity instanceof Pig pig) {
            put(state, "saddle", pig.hasSaddle());
        }
        else if (entity instanceof Camel camel) {
            put(state, "sitting", camel.isSitting());
            put(state, "dashing", camel.isDashing());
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
        else if (entity instanceof Zombie zombie) {
            boolean baby = bool(state, "baby"), arms = bool(state, "arms");
            var equipment = zombie.getEquipment();
            if (equipment == null) throw new IllegalArgumentException("equipment");
            Map<EquipmentSlot, ItemStack> items = new java.util.EnumMap<>(EquipmentSlot.class);
            for (EquipmentSlot slot : new EquipmentSlot[]{EquipmentSlot.HAND, EquipmentSlot.OFF_HAND,
                    EquipmentSlot.FEET, EquipmentSlot.LEGS, EquipmentSlot.CHEST, EquipmentSlot.HEAD}) {
                items.put(slot, itemDecode(state.get("item_" + slot.name())));
            }
            String swing = state.get("swing");
            if (!java.util.Set.of("NONE", "MAIN", "OFF").contains(swing)) throw new IllegalArgumentException("swing");
            if (zombie.isBaby() != baby) zombie.setBaby(baby);
            if (zombie.isArmsRaised() != arms) zombie.setArmsRaised(arms);
            items.forEach(equipment::setItem);
            if ("MAIN".equals(swing)) zombie.swingMainHand();
            if ("OFF".equals(swing)) zombie.swingOffHand();
        }
        else if (entity instanceof Fox fox) {
            boolean sitting = bool(state, "sitting"), crouching = bool(state, "crouching");
            boolean sleeping = bool(state, "sleeping"), leaping = bool(state, "leaping");
            boolean interested = bool(state, "interested"), faceplanted = bool(state, "faceplanted");
            if (fox.isSitting() != sitting) fox.setSitting(sitting);
            if (fox.isCrouching() != crouching) fox.setCrouching(crouching);
            if (fox.isSleeping() != sleeping) fox.setSleeping(sleeping);
            if (fox.isLeaping() != leaping) fox.setLeaping(leaping);
            if (fox.isInterested() != interested) fox.setInterested(interested);
            if (fox.isFaceplanted() != faceplanted) fox.setFaceplanted(faceplanted);
        }
        else if (entity instanceof PolarBear bear) {
            boolean standing = bool(state, "standing");
            if (bear.isStanding() != standing) bear.setStanding(standing);
        }
        else if (entity instanceof Pig pig) {
            boolean saddle = bool(state, "saddle");
            if (pig.hasSaddle() != saddle) pig.setSaddle(saddle);
        }
        else if (entity instanceof Camel camel) {
            boolean sitting = bool(state, "sitting"), dashing = bool(state, "dashing");
            if (camel.isSitting() != sitting) camel.setSitting(sitting);
            if (camel.isDashing() != dashing) camel.setDashing(dashing);
        }
        else {
            throw new IllegalArgumentException("unsupported entity");
        }
    }
}

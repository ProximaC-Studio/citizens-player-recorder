# Citizens Player Recorder 1.0.1
# Configuration is read when a recording or playback starts.
cpr_settings:
    type: data
    max_seconds: 60
    randomize_loops: true

cpr_command:
    type: command
    debug: false
    name: record
    description: Record player actions and replay them on Citizens NPCs.
    usage: /record help
    permission: recorder.admin;recorder.record;recorder.play;recorder.manage
    tab complete:
        - define sub <context.args.first||help>
        - if <context.args.size> <= 1 && !<context.raw_args.ends_with[<&sp>]>:
            - determine start|stop|cancel|play|loop|random|pause|resume|stopnpc|stopall|list|delete|info|speed|help
        - if <context.args.is_empty>:
            - determine start|stop|cancel|play|loop|random|pause|resume|stopnpc|stopall|list|delete|info|speed|help
        - if <context.args.size> <= 2 && <[sub]> in play|loop|delete|info:
            - determine <server.flag[cpr_records].keys||<list>>
        - determine <list>
    script:
        - if <context.source_type> != PLAYER:
            - narrate "This command requires a player."
            - stop
        - define sub <context.args.first.to_lowercase||help>
        - if <[sub]> !in start|stop|cancel|play|loop|random|pause|resume|stopnpc|stopall|list|delete|info|speed|help:
            - narrate "<&c>Unknown subcommand. Use /record help."
            - stop
        - define permission play
        - if <[sub]> in start|stop|cancel:
            - define permission record
        - if <[sub]> in delete|stopall:
            - define permission manage
        - if <[sub]> == help:
            - define permission ""
        - if <[permission]> != "" && !<player.is_op> && !<player.has_permission[recorder.admin]> && !<player.has_permission[recorder.<[permission]>]>:
            - narrate "<&c>Missing recorder.<[permission]> permission."
            - stop
        - if <[sub]> == help:
            - narrate "<&6>Recorder <&7>— /record start <&lt>name<&gt>, stop, cancel"
            - narrate "<&7>/record play|loop <&lt>name<&gt>  /record random"
            - narrate "<&7>/record pause|resume|stopnpc|stopall"
            - narrate "<&7>/record list|delete <&lt>name<&gt>|info <&lt>name<&gt>|speed <&lt>0.25-2<&gt>"
            - stop
        - if <[sub]> in start|play|loop|delete|info|speed:
            - if <context.args.size> != 2:
                - narrate "<&c>Usage: /record <[sub]> <&lt>value<&gt>"
                - stop
        - else if <context.args.size> != 1:
            - narrate "<&c>Use /record help for command usage."
            - stop
        - if <[sub]> in start|play|loop|delete|info:
            - define name <context.args.get[2].to_lowercase>
            - if <[name]> !matches regex:^[a-z0-9_-]{1,32}$:
                - narrate "<&c>Names must contain 1–32 lowercase letters, digits, underscores or hyphens."
                - stop
        - if <[sub]> == start:
            - if <player.has_flag[cpr_capture]>:
                - narrate "<&c>You are already recording."
                - stop
            - if <server.has_flag[cpr_records.<[name]>]> || <server.has_flag[cpr_reserved.<[name]>]>:
                - narrate "<&c>That name already exists or is being recorded."
                - stop
            - flag server cpr_reserved.<[name]>:<player.uuid>
            - flag player cpr_capture:recording
            - flag player cpr_main:!
            - flag player cpr_off:!
            - narrate "<&a>Recording <[name]>. Use /record stop to save."
            - run cpr_capture_task def.name:<[name]> def.who:<player> instantly
            - stop
        - if <[sub]> in stop|cancel:
            - if !<player.has_flag[cpr_capture]>:
                - narrate "<&c>You are not recording."
                - stop
            - if <[sub]> == stop:
                - flag player cpr_capture:finish
                - narrate "<&a>Finishing recording."
            - else:
                - flag player cpr_capture:cancel
                - narrate "<&e>Discarding recording."
            - stop
        - if <[sub]> == list:
            - define names <server.flag[cpr_records].keys||<list>>
            - if <[names].is_empty>:
                - narrate "<&7>No saved recordings."
                - stop
            - foreach <[names]> as:name:
                - define count <server.flag[cpr_records.<[name]>.count]>
                - narrate "<&6><[name]> <&7>— <[count].div[20]> seconds"
            - stop
        - if <[sub]> in play|loop|delete|info:
            - if !<server.has_flag[cpr_records.<[name]>]>:
                - narrate "<&c>Recording not found."
                - stop
        - if <[sub]> == info:
            - define record <server.flag[cpr_records.<[name]>]>
            - narrate "<&6><[name]> <&7>— <[record].get[count]> ticks, <[record].get[count].div[20]> seconds, recorded by <[record].get[author]>."
            - stop
        - if <[sub]> == delete:
            - foreach <server.npcs_flagged[cpr_assignment]> as:actor:
                - if <[actor].flag[cpr_assignment.name]> == <[name]>:
                    - narrate "<&c>Stop NPCs using this recording before deleting it."
                    - stop
            - flag server cpr_records.<[name]>:!
            - narrate "<&a>Deleted <[name]>."
            - stop
        - if <[sub]> == stopall:
            - foreach <server.npcs_flagged[cpr_assignment]> as:actor:
                - inject cpr_release
            - narrate "<&a>Stopped all recorder playback."
            - stop
        - define actor <player.selected_npc||null>
        - if <[actor]> == null:
            - narrate "<&c>Select a Citizens NPC with /npc select <&lt>id<&gt>."
            - stop
        - if <[sub]> in play|loop|random:
            - if !<[actor].is_spawned>:
                - narrate "<&c>The selected NPC must be spawned."
                - stop
            - # NPCTag.type resolves to the Denizen object type (NPC).
            - if <[actor].entity_type> != PLAYER:
                - narrate "<&c>The selected NPC must be a player-type NPC."
                - stop
        - if <[sub]> == random:
            - define names <server.flag[cpr_records].keys||<list>>
            - if <[names].is_empty>:
                - narrate "<&c>No saved recordings."
                - stop
            - define name <[names].random>
        - if <[sub]> in play|loop|random:
            - if <[actor].has_flag[cpr_restore]>:
                - inject cpr_restore_task
            - if <[actor].has_flag[cpr_assignment]>:
                - inject cpr_release
            - define looping true
            - if <[sub]> == play:
                - define looping false
            - define original <map[base=<[actor].location>;look=<[actor].lookclose>;sneak=<[actor].is_sneaking>]>
            - define original <[original].with[equipment].as[<proc[cpr_equipment].context[<[actor]>]>]>
            - define assignment <map[name=<[name]>;loop=<[looping]>;speed=1;paused=false]>
            - define assignment <[assignment].with[original].as[<[original]>]>
            - flag <[actor]> cpr_assignment:<[assignment]>
            - run cpr_play_task def.actor:<[actor]> instantly
            - narrate "<&a>Started <[name]> on NPC <[actor].id>."
            - stop
        - if !<[actor].has_flag[cpr_assignment]>:
            - narrate "<&c>This NPC has no recorder assignment."
            - stop
        - choose <[sub]>:
            - case pause:
                - flag <[actor]> cpr_assignment.paused:true
                - narrate "<&a>Playback paused."
            - case resume:
                - flag <[actor]> cpr_assignment.paused:false
                - narrate "<&a>Playback resumed."
            - case stopnpc:
                - inject cpr_release
                - narrate "<&a>Playback stopped."
            - case speed:
                - define speed <context.args.get[2]>
                - if !<[speed].is_decimal>:
                    - narrate "<&c>Speed must be a number from 0.25 to 2."
                    - stop
                - if <[speed]> < 0.25 || <[speed]> > 2:
                    - narrate "<&c>Speed must be from 0.25 to 2."
                    - stop
                - flag <[actor]> cpr_assignment.speed:<[speed]>
                - narrate "<&a>Playback speed set to <[speed]>."

# Capture equipment as actual ItemTags, including item metadata.
cpr_equipment:
    type: procedure
    debug: false
    definitions: who
    script:
        - define equipment <[who].equipment_map>
        - define result <map>
        - define result <[result].with[hand].as[<[who].item_in_hand>]>
        - define result <[result].with[offhand].as[<[who].item_in_offhand>]>
        - define result <[result].with[head].as[<[equipment].get[helmet]||air>]>
        - define result <[result].with[chest].as[<[equipment].get[chestplate]||air>]>
        - define result <[result].with[legs].as[<[equipment].get[leggings]||air>]>
        - define result <[result].with[boots].as[<[equipment].get[boots]||air>]>
        - determine <[result]>

cpr_capture_task:
    type: task
    debug: false
    definitions: name|who
    script:
        - define origin <[who].location>
        - define angle <[origin].yaw.to_radians>
        - define frames <list>
        - define previous <map>
        - define limit <script[cpr_settings].data_key[max_seconds].mul[20]>
        - while <[who].is_online> && <[who].has_flag[cpr_capture]> && <[who].flag[cpr_capture]> == recording && <[frames].size> < <[limit]>:
            - define loc <[who].location>
            - if <[loc].world> != <[origin].world>:
                - flag <[who]> cpr_capture:cancel
                - while stop
            - define pos <[loc].sub[<[origin]>].rotate_around_y[<[angle]>]>
            - define frame <map[pos=<[pos]>;yaw=<[loc].yaw.sub[<[origin].yaw>]>;pitch=<[loc].pitch>;sneak=<[who].is_sneaking>;sprint=<[who].is_sprinting>;ground=<[who].is_on_ground>]>
            - if <[who].has_flag[cpr_main]>:
                - define frame <[frame].with[main].as[true]>
                - flag <[who]> cpr_main:!
            - if <[who].has_flag[cpr_off]>:
                - define frame <[frame].with[off].as[true]>
                - flag <[who]> cpr_off:!
            - define equipment <proc[cpr_equipment].context[<[who]>]>
            - if <[equipment]> != <[previous]>:
                - define frame <[frame].with[equipment].as[<[equipment]>]>
                - define previous <[equipment]>
            - define frames:->:<[frame]>
            - wait 1t
        - define save false
        - if <[who].is_online> && <[who].has_flag[cpr_capture]>:
            - if <[who].flag[cpr_capture]> == finish || <[frames].size> >= <[limit]> && <[who].flag[cpr_capture]> == recording:
                - define save true
        - if <[save]> && !<[frames].is_empty>:
            - define record <map[count=<[frames].size>;author=<[who].name>;version=1]>
            - define record <[record].with[frames].as[<[frames]>]>
            - flag server cpr_records.<[name]>:<[record]>
            - narrate "<&a>Saved <[name]> (<[frames].size.div[20]> seconds)." targets:<[who]>
        - flag server cpr_reserved.<[name]>:!
        - if <[who].is_online>:
            - flag <[who]> cpr_capture:!
            - flag <[who]> cpr_main:!
            - flag <[who]> cpr_off:!

cpr_events:
    type: world
    debug: false
    events:
        on player animates:
            - if !<player.has_flag[cpr_capture]>:
                - stop
            - if <context.animation> == ARM_SWING:
                - flag player cpr_main:true
            - else if <context.animation> == OFF_ARM_SWING:
                - flag player cpr_off:true
        on player quits:
            - flag player cpr_capture:!
            - flag player cpr_main:!
            - flag player cpr_off:!
        on player joins:
            - flag player cpr_capture:!
            - flag player cpr_main:!
            - flag player cpr_off:!
        on scripts loaded:
            - if <context.had_error>:
                - stop
            - flag server cpr_reserved:!
            - flag server cpr_boot:<util.random_uuid>
            - foreach <server.online_players> as:who:
                - flag <[who]> cpr_capture:!
                - flag <[who]> cpr_main:!
                - flag <[who]> cpr_off:!
            - foreach <server.npcs_flagged[cpr_assignment]> as:actor:
                - flag <[actor]> cpr_live:!
                - flag <[actor]> cpr_live_boot:!
                - if !<[actor].flag[cpr_assignment.loop]>:
                    - inject cpr_release
            - run cpr_watchdog def.boot:<server.flag[cpr_boot]> instantly

# One queue per NPC. The watchdog restarts persisted loops when an NPC returns.
cpr_watchdog:
    type: task
    debug: false
    definitions: boot
    script:
        - while <server.flag[cpr_boot]||none> == <[boot]>:
            - foreach <server.npcs> as:actor:
                - if <[actor].is_spawned>:
                    - if <[actor].has_flag[cpr_restore]>:
                        - inject cpr_restore_task
                    # Citizens may load its NPCs after the scripts-loaded event.
                    - if <[actor].has_flag[cpr_assignment]> && <[actor].flag[cpr_live_boot]||none> != <[boot]>:
                        - flag <[actor]> cpr_live:!
                        - flag <[actor]> cpr_live_boot:!
                    - if <[actor].has_flag[cpr_assignment]> && !<[actor].has_flag[cpr_live]>:
                        - if <[actor].flag[cpr_assignment.loop]>:
                            - run cpr_play_task def.actor:<[actor]> instantly
                        - else:
                            - inject cpr_release
            - wait 1s

cpr_play_task:
    type: task
    debug: false
    definitions: actor
    script:
        - define name <[actor].flag[cpr_assignment.name]>
        - if !<server.has_flag[cpr_records.<[name]>]>:
            - inject cpr_release
            - stop
        - define frames <server.flag[cpr_records.<[name]>.frames]>
        - define count <[frames].size>
        - if <[count]> < 1:
            - inject cpr_release
            - stop
        - define base <[actor].flag[cpr_assignment.original.base]>
        - define angle <[base].yaw.to_radians.mul[-1]>
        - define token <util.random_uuid>
        - define boot <server.flag[cpr_boot]>
        - flag <[actor]> cpr_live:<[token]>
        - flag <[actor]> cpr_live_boot:<[boot]>
        - lookclose <[actor]> state:false
        - walk <[actor]> stop
        - define cursor 0
        - define next 0
        # Stagger the first cycle without skipping equipment or actions.
        - if <[actor].flag[cpr_assignment.loop]> && <script[cpr_settings].data_key[randomize_loops]>:
            - define delay <util.random.int[0].to[20]>
            - if <[delay]> > 0:
                - wait <[delay]>t
        - while <[actor].is_spawned> && <[actor].flag[cpr_live]||none> == <[token]> && <server.flag[cpr_boot]||none> == <[boot]>:
            - if <[actor].flag[cpr_assignment.paused]>:
                - wait 1t
                - while next
            - if !<[actor].flag[cpr_assignment.loop]> && <[cursor]> >= <[count]>:
                - inject cpr_release
                - stop
            # Apply each crossed frame's discrete actions once, even at 2x.
            - while <[next]> <= <[cursor].round_down>:
                - define index <[next].mod[<[count]>].add[1]>
                - define frame <[frames].get[<[index]>]>
                - if <[frame].contains[equipment]>:
                    - define eq <[frame].get[equipment]>
                    - equip <[actor]> hand:<[eq].get[hand]> offhand:<[eq].get[offhand]> head:<[eq].get[head]> chest:<[eq].get[chest]> legs:<[eq].get[legs]> boots:<[eq].get[boots]>
                - if <[frame].get[main]||false>:
                    - animate <[actor]> animation:ARM_SWING
                - if <[frame].get[off]||false>:
                    - animate <[actor]> animation:ARM_SWING_OFFHAND
                - if <[frame].get[sneak]> != <[actor].is_sneaking>:
                    - if <[frame].get[sneak]>:
                        - sneak <[actor]> start
                    - else:
                        - sneak <[actor]> stop
                - define next:++
            - define index <[cursor].round_down.mod[<[count]>].add[1]>
            - define frame <[frames].get[<[index]>]>
            - define pos <[frame].get[pos].as[location]>
            - define yaw <[frame].get[yaw]>
            - define pitch <[frame].get[pitch]>
            # Interpolate position and rotation between samples at slow speeds.
            - define fraction <[cursor].sub[<[cursor].round_down>]>
            - if <[fraction]> > 0 && ( <[index]> < <[count]> || <[actor].flag[cpr_assignment.loop]> ):
                - define following <[frames].get[<[index].mod[<[count]>].add[1]>]>
                - define endpos <[following].get[pos].as[location]>
                - define pos <[pos].add[<[endpos].sub[<[pos]>].mul[<[fraction]>]>]>
                - define dyaw <[following].get[yaw].sub[<[yaw]>].add[540].mod[360].sub[180]>
                - define yaw <[yaw].add[<[dyaw].mul[<[fraction]>]>]>
                - define pitch <[pitch].add[<[following].get[pitch].sub[<[pitch]>].mul[<[fraction]>]>]>
            - define target <[base].add[<[pos].rotate_around_y[<[angle]>]>].with_yaw[<[base].yaw.add[<[yaw]>]>].with_pitch[<[pitch]>]>
            - teleport <[actor]> <[target]>
            - look <[actor]> yaw:<[base].yaw.add[<[yaw]>]> pitch:<[pitch]>
            - define cursor <[cursor].add[<[actor].flag[cpr_assignment.speed]>]>
            - wait 1t
        - if <[actor].flag[cpr_live]||none> == <[token]>:
            - flag <[actor]> cpr_live:!

# Release is injected with an 'actor' definition. Restore after spawn if needed.
cpr_release:
    type: task
    debug: false
    script:
        - flag <[actor]> cpr_live:!
        - flag <[actor]> cpr_live_boot:!
        - if <[actor].has_flag[cpr_assignment]>:
            - flag <[actor]> cpr_restore:<[actor].flag[cpr_assignment.original]>
            - flag <[actor]> cpr_assignment:!
            - if <[actor].is_spawned>:
                - inject cpr_restore_task

cpr_restore_task:
    type: task
    debug: false
    script:
        - define original <[actor].flag[cpr_restore]>
        - define eq <[original].get[equipment]>
        - walk <[actor]> stop
        - teleport <[actor]> <[original].get[base]>
        - equip <[actor]> hand:<[eq].get[hand]> offhand:<[eq].get[offhand]> head:<[eq].get[head]> chest:<[eq].get[chest]> legs:<[eq].get[legs]> boots:<[eq].get[boots]>
        - if <[original].get[sneak]>:
            - sneak <[actor]> start
        - else:
            - sneak <[actor]> stop
        - lookclose <[actor]> state:<[original].get[look]>
        - flag <[actor]> cpr_restore:!

# Optional test harness. Load only on an isolated test server.
# Run from the console with: ex run cpr_smoke instantly
cpr_smoke:
    type: task
    debug: false
    script:
        - if <server.has_flag[cpr_records.cpr_smoke_test]>:
            - narrate "CPR smoke aborted. The test recording name is already in use."
            - stop
        - define base <server.worlds.first.spawn_location.with_yaw[90]>
        - create player CPRSmokeTest <[base]> save:created
        - define actor <entry[created].created_npc>
        - if <[actor].entity_type> != PLAYER:
            - narrate "CPR smoke FAIL. Player NPC entity type was not recognized."
            - remove <[actor]>
            - stop
        - define eq <proc[cpr_equipment].context[<[actor]>]>
        - define frames <list>
        - repeat 20:
            - define pos <location[<[value].div[20]>,0,0]>
            - define frame <map[pos=<[pos]>;yaw=0;pitch=0;sneak=false;sprint=false;ground=true]>
            - if <[value]> == 1:
                - define frame <[frame].with[equipment].as[<[eq]>].with[main].as[true]>
            - if <[value]> == 10:
                - define frame <[frame].with[sneak].as[true].with[off].as[true]>
            - define frames:->:<[frame]>
        - define rec <map[count=20;author=SmokeTest;version=1]>
        - define rec <[rec].with[frames].as[<[frames]>]>
        - flag server cpr_records.cpr_smoke_test:<[rec]>
        - define original <map[base=<[base]>;look=<[actor].lookclose>;sneak=<[actor].is_sneaking>;equipment=<[eq]>]>
        - define assignment <map[name=cpr_smoke_test;loop=true;speed=0.5;paused=false]>
        - define assignment <[assignment].with[original].as[<[original]>]>
        - flag <[actor]> cpr_assignment:<[assignment]>
        - run cpr_play_task def.actor:<[actor]> instantly
        - wait 2s
        - define passed true
        - if !<[actor].has_flag[cpr_live]>:
            - define passed false
        - flag <[actor]> cpr_assignment.paused:true
        - flag <[actor]> cpr_assignment.speed:2
        - wait 5t
        - flag <[actor]> cpr_assignment.paused:false
        - wait 5t
        - inject cpr_release
        - if <[actor].has_flag[cpr_assignment]> || <[actor].has_flag[cpr_live]> || <[actor].has_flag[cpr_restore]>:
            - define passed false
        - if <[actor].location.distance[<[base]>]> > 0.1:
            - define passed false
        - flag server cpr_records.cpr_smoke_test:!
        - remove <[actor]>
        - if <[passed]>:
            - narrate "CPR smoke PASS. Synthetic playback and restoration completed."
        - else:
            - narrate "CPR smoke FAIL. Inspect the console and NPC state."

# Optional smoke test. Load only on an isolated test server.
# Run from the console with: ex run cpr_animal_smoke instantly
cpr_animal_smoke:
    type: task
    debug: false
    script:
        - if <server.has_flag[cpr_records.cpr_animal_smoke]>:
            - narrate "CPR animal smoke aborted. Test recording already exists."
            - stop
        - define base <server.worlds.first.spawn_location.with_yaw[90]>
        - create wolf CPRAnimalSmoke <[base]> save:created
        - define actor <entry[created].created_npc>
        - adjust <[actor]> has_ai:false
        - define passed true
        - define state <map[sitting=true]>
        - inject cpr_apply_animal_state
        - if !<proc[cpr_animal_state].context[<[actor]>].get[sitting]>:
            - define passed false
        - define original <map[base=<[base]>;look=<[actor].lookclose>;animal=<[state]>]>
        - define frames <list>
        - repeat 20:
            - define pos <location[<[value].div[20]>,0,0]>
            - define frame <map[pos=<[pos]>;yaw=0;pitch=0]>
            - if <[value]> == 1:
                - define frame <[frame].with[animal].as[<map[sitting=false]>]>
            - define frames:->:<[frame]>
        - define rec <map[count=20;author=SmokeTest;version=2;entity_type=WOLF]>
        - define rec <[rec].with[frames].as[<[frames]>]>
        - flag server cpr_records.cpr_animal_smoke:<[rec]>
        - define assignment <map[name=cpr_animal_smoke;loop=true;speed=1;paused=false]>
        - define assignment <[assignment].with[original].as[<[original]>]>
        - flag <[actor]> cpr_assignment:<[assignment]>
        - run cpr_play_task def.actor:<[actor]> instantly
        # Loop playback may be staggered by up to 20 ticks.
        - wait 25t
        - if !<[actor].has_flag[cpr_live]> || <proc[cpr_animal_state].context[<[actor]>].get[sitting]>:
            - define passed false
        - inject cpr_release
        - if !<proc[cpr_animal_state].context[<[actor]>].get[sitting]>:
            - define passed false
        - flag server cpr_records.cpr_animal_smoke:!
        - remove <[actor]>
        - create fox CPRFoxSmoke <[base]> save:fox
        - define actor <entry[fox].created_npc>
        - adjust <[actor]> has_ai:false
        - define state <map[sitting=true;crouching=true;sleeping=false]>
        - inject cpr_apply_animal_state
        - define actual <proc[cpr_animal_state].context[<[actor]>]>
        - if !<[actual].get[sitting]> || !<[actual].get[crouching]> || <[actual].get[sleeping]>:
            - define passed false
        - remove <[actor]>
        - if <[passed]>:
            - narrate "CPR animal smoke PASS."
        - else:
            - narrate "CPR animal smoke FAIL. Check console and NPC state."

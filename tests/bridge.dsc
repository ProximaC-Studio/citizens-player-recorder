# Load only on an isolated test server with the state bridge.
# Run: ex run cpr_bridge_test instantly
cpr_bridge_test:
    type: task
    debug: false
    script:
        - define failures 0
        - define fixtures <map>
        - define fixtures <[fixtures].with[sheep].as[CPR1_AAAAAwAFY29sb3IAA1JFRAAHc2hlYXJlZAAEdHJ1ZQAEdHlwZQAFU0hFRVA]>
        - define fixtures <[fixtures].with[horse].as[CPR1_AAAABgAFY29sb3IABUJST1dOAAZlYXRpbmcABWZhbHNlAAdyZWFyaW5nAAR0cnVlAAZzYWRkbGUABHRydWUABXN0eWxlAAVXSElURQAEdHlwZQAFSE9SU0U]>
        - define fixtures <[fixtures].with[parrot].as[CPR1_AAAAAwAFY29sb3IABEJMVUUAB3NpdHRpbmcABHRydWUABHR5cGUABlBBUlJPVA]>
        - define fixtures <[fixtures].with[panda].as[CPR1_AAAABgAGZWF0aW5nAAVmYWxzZQAHb25fYmFjawAFZmFsc2UAB3JvbGxpbmcABHRydWUAB3NpdHRpbmcABHRydWUACHNuZWV6aW5nAAVmYWxzZQAEdHlwZQAFUEFOREE]>
        - define fixtures <[fixtures].with[bee].as[CPR1_AAAABAAFYW5nZXIAAjIwAAZuZWN0YXIABHRydWUABXN0dW5nAAR0cnVlAAR0eXBlAANCRUU]>
        - define fixtures <[fixtures].with[zombie].as[CPR1_AAAACgAEYXJtcwAEdHJ1ZQAEYmFieQAEdHJ1ZQAKaXRlbV9DSEVTVAABLQAJaXRlbV9GRUVUAAEtAAlpdGVtX0hBTkQAAS0ACWl0ZW1fSEVBRAABLQAJaXRlbV9MRUdTAAEtAA1pdGVtX09GRl9IQU5EAAEtAAVzd2luZwAETk9ORQAEdHlwZQAGWk9NQklF]>
        - define fixtures <[fixtures].with[fox].as[CPR1_AAAABwAJY3JvdWNoaW5nAAR0cnVlAAtmYWNlcGxhbnRlZAAFZmFsc2UACmludGVyZXN0ZWQABHRydWUAB2xlYXBpbmcABWZhbHNlAAdzaXR0aW5nAAR0cnVlAAhzbGVlcGluZwAFZmFsc2UABHR5cGUAA0ZPWA]>
        - define fixtures <[fixtures].with[polar_bear].as[CPR1_AAAAAgAIc3RhbmRpbmcABHRydWUABHR5cGUAClBPTEFSX0JFQVI]>
        - define fixtures <[fixtures].with[pig].as[CPR1_AAAAAgAGc2FkZGxlAAR0cnVlAAR0eXBlAANQSUc]>
        - define fixtures <[fixtures].with[camel].as[CPR1_AAAAAwAHZGFzaGluZwAFZmFsc2UAB3NpdHRpbmcABHRydWUABHR5cGUABUNBTUVM]>
        - foreach <[fixtures]> key:mob as:token:
            - create <[mob]> CPRTest <server.worlds.first.spawn_location> save:created
            - define actor <entry[created].created_npc>
            - adjust <[actor]> has_ai:false
            - define original <[actor].cpr_state||none>
            - if !<[original].starts_with[CPR1_]>:
                - narrate "CPRTEST FAIL read <[mob]>"
                - define failures:++
            - else:
                - adjust <[actor]> cpr_state:<[token]>
                - define actual <[actor].cpr_state||none>
                - if <[actual]> != <[token]>:
                    - narrate "CPRTEST FAIL apply <[mob]>"
                    - define failures:++
                - else:
                    - narrate "CPRTEST OK <[mob]>"
                - adjust <[actor]> cpr_state:<[original]>
            # Exercise the actual playback queue and restoration with a synthetic path.
            - if <[original].starts_with[CPR1_]>:
                - define base <[actor].location>
                - define saved <map[base=<[base]>;look=<[actor].lookclose>;bridge_state=<[original]>]>
                - define frames <list>
                - repeat 12:
                    - define pos <location[<[value].div[10]>,0,0]>
                    - define frame <map[pos=<[pos]>;yaw=0;pitch=0]>
                    - if <[value]> == 1:
                        - define frame <[frame].with[animal].as[<[token]>]>
                    - define frames:->:<[frame]>
                - define record <map[count=12;author=Smoke;version=2;entity_type=<[actor].entity_type>;state_backend=bridge]>
                - define record <[record].with[frames].as[<[frames]>]>
                - flag server cpr_records.cpr_bridge_smoke:<[record]>
                - define assignment <map[name=cpr_bridge_smoke;loop=false;speed=1;paused=false;state_backend=bridge]>
                - define assignment <[assignment].with[original].as[<[saved]>]>
                - flag <[actor]> cpr_assignment:<[assignment]>
                - run cpr_play_task def.actor:<[actor]> instantly
                - wait 3t
                - if !<[actor].has_flag[cpr_live]> || <[actor].location.distance[<[base]>]> < 0.05:
                    - narrate "CPRTEST FAIL playback <[mob]>"
                    - define failures:++
                - define expected_state <[original]>
                - inject cpr_release
                - wait 2t
                - if <[actor].location.distance[<[base]>]> > 0.1 || <[actor].cpr_state||none> != <[expected_state]>:
                    - narrate "CPRTEST FAIL restore <[mob]>"
                    - define failures:++
                - flag server cpr_records.cpr_bridge_smoke:!
            - remove <[actor]>
        - narrate "CPRTEST COMPLETE failures=<[failures]>"

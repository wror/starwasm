# frp: 12.5 direct
# Persistence (12.5): gather all the state into one value (a lift), load
# its initial value (state0) before building the logic and pass its
# parts to every hold and accum, and on a save event snapshot the
# state and write it to disk.
#
# Both halves are direct: an initial value is just a definition's
# initial value (from a constant here, as if loaded), and the state
# saved is a lift of the parts, written out on save by an observer (a
# snapshot, with the fresh-flag pattern of c06_select so that it prints
# only on the save). But the starwasm way is different: run.mjs and
# bin/starserve have --journal=FILE, which records every input line and
# replays them at start, so the state comes back without a State class
# or save events (event sourcing; the journal grows, and a program
# changed between runs replays old inputs into new logic).
STATE0 = struct(count = 7, last = "seven")   # as if loaded from disk
item : ""
count : (count if count else STATE0.count) + (1 if item else 0)
last : item if item else STATE0.last
state : struct(count = count, last = last)
save:
    requested: False
saved:
    at: save.id
    fresh: save.requested and save.id != saved.at and state.count >= 0
    data: repr(state)
print("state:", state)
print("save to disk:", saved.data) if saved.fresh else None

# frp: 12.2 workaround
# Pausing a game (listing 12.2): pausableClock(sPause, sResume, clock)
# gives a game clock that stops while paused: the pause time is a
# snapshot of the clock at sPause, and the time lost is accumulated at
# sResume (a snapshot of the pause time and the clock). Main clock 1 to
# 7, paused from 3 to 6: the game clock reads 3 throughout, then 4.
#
# The pause and resume events are a merge, folded into the pause state.
# The fold must read the clock (to capture it), so a clock tick re-runs
# it on the last event: re-running the pause would capture the clock
# again, so the fold remembers the id of the event it applied (the
# stale-event pattern). The game clock is then a lift, as in the book.
# (The book's listener prints on each transaction, including the pause
# and resume themselves; an observer prints only when a value changes.)
main_clock : 0.0
pause:
    kind: "pause"
resume:
    kind: "resume"
ev : pause ?? resume

def step(s, e, clock):
    if e.id == s.seen.get(e.kind, 0):
        return s              # already applied (a re-run for a clock tick)
    seen = dict(s.seen)
    seen[e.kind] = e.id
    if e.kind == "pause":
        return struct(paused_at = clock, lost = s.lost, seen = seen)
    if s.paused_at < 0:
        return struct(paused_at = -1.0, lost = s.lost, seen = seen)
    return struct(paused_at = -1.0, lost = s.lost + (clock - s.paused_at), seen = seen)

START = struct(paused_at = -1.0, lost = 0.0, seen = {"pause": 1, "resume": 1})
pz : step(pz if pz else START, ev, main_clock)
game_clock : (pz.paused_at if pz.paused_at >= 0 else main_clock) - pz.lost
print("main=%s game=%s" % (main_clock, game_clock))

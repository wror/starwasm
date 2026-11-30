# frp: 14.3 workaround
# Stream as a drop-in replacement for callbacks (14.3, listings 14.1 to
# 14.4): a Player publishing paused, seconds and ended, first through a
# listener interface, then as two cells and a stream; a Controller that
# plays the next track when one ends. The caveat (14.3.1): the controller
# can't call play() from the ended listener (send() inside a listener),
# so either hand it to another thread (and observe a moment between
# tracks when nothing plays, the transition not being atomic) or, "the
# radical way", make play a stream: seconds = sPlay.map(t -> 0).merge(
# ...).hold(0), all in FRP.
#
# Only the radical way exists here, and it's natural: the player's state
# is a fold over its events (ended, ticks of playback), the next track
# is chosen in the same update as the end, and seconds reset with it, so
# there's no observable moment between tracks. (Telling the real player
# to play is the host's job: an output, like M_call.) One more instance
# of the stale-event problem, found by this test: the fold reads pause,
# so un-pausing re-ran it on the last tick and added a second that never
# played. It remembers the last event it applied.
PLAYLIST = ["intro", "song", "outro"]
player_ev:                    # from the player's I/O: a playback tick or the end
    kind: "none"
pause : False

def step(p, e, paused):
    if e.id == p.seen:
        return p              # re-run for a change of pause: already applied
    if e.kind == "ended":
        i = p.track + 1
        return struct(track = i, seconds = 0, idle = i >= len(PLAYLIST), seen = e.id)
    if e.kind == "tick" and not paused and not p.idle:
        return struct(track = p.track, seconds = p.seconds + 1, idle = False, seen = e.id)
    return struct(track = p.track, seconds = p.seconds, idle = p.idle, seen = e.id)

player : step(player if player else struct(track = 0, seconds = 0, idle = False, seen = 0), player_ev, pause)
playing : PLAYLIST[player.track] if not player.idle else "(nothing)"
print("playing:", playing, "| seconds:", player.seconds, "| paused:", pause)

# frp: 2.13 direct
# Referential transparency, "don't modify state visible outside" (table
# 2.1), the example: from timestamped mouse events, the positions of
# mouse-down events and the time of the last one. Sodium: filter, map
# to a tuple, then split it with two maps, one held.
#
# Here, the filter keeps the previous value when the event isn't a down
# (a self-reference), and each part is a definition reading it: no
# tuple or split needed. (Before the first down, down is the identity,
# and with contagious None that leaves it unset: nothing reading it runs,
# which here is what's wanted, though nothing says so. The move before
# the first down is in fact rejected, as down would be None: since
# rejected updates are reported, c02_rt_split.err shows it.)
mouse:
    type: "move"
    x: 0
    y: 0
    time: 0
down : mouse if mouse.type == "down" else down
down_pos : (down.x, down.y)
last_down_time : down.time
print("down at", down_pos, "time", last_down_time)

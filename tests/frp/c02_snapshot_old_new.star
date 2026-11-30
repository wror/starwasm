# frp: 2.9.4 workaround
# Does snapshot see the new value or the old value (2.9.4)? In Sodium, an
# event that both updates cell A (through hold) and snapshots it sees A's
# value from before the transaction: hold's updates are made at its
# end.
#
# In starwasm a definition sees the values of this transaction:
# everything above it in the program is already recomputed. Only a
# self-reference sees the previous value. So below, the click updates
# count, and `seen` (which reads count) sees the new count, where a
# Sodium snapshot would see the old one. To get the old value, keep it:
# `before` holds count's value from before the click, using the same
# trick as c02_translate (a field remembering the click's id).
click:
    clicked: False
count : count + (1 if click.clicked else 0)
seen : "count %d" % count     # Sodium's snapshot would give count - 1
history:
    at: click.id
    before: history.now if history.now else 0
    now: count
print("seen:", seen, "| before the click:", history.before)

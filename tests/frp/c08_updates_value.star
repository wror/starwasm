# frp: 8.4 workaround
# updates and value (8.4, listings 8.4, 8.5): Operational.updates(x)
# is a stream of x's steps (not its current value); value(x) fires
# once with the current value, then the steps (listing 8.5 shows the
# trap: outside a transaction, the first value is missed). Neither
# filters out equal values.
#
# Every observer is value(x) in a transaction: it runs with the current
# value on the first run (so listing 8.5's trap can't happen), then
# after each step. updates(x) needs a guard that skips the first run (a
# counter of x's steps). Unlike Sodium, a computed variable's steps are
# only real changes (equal values are filtered, which Sodium leaves to
# calm, chapter 12); an assigned variable steps on every assignment.
x : 1
print("value:", x)
steps : steps + 1 if x or not x else 0     # (reads x: counts its steps)
print("updates:", x) if steps > 1 else None

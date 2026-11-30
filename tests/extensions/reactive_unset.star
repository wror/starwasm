# A definition that is None on the first run, where it doesn't allow it,
# leaves its variable unset (the observers reading it don't run until an
# update computes it). That is reported on stderr at the end of the first
# run, unless the program reads the variable's errors, or the None is a
# relation's with no member yet (waiting for input, by design), or an
# error's (whose traceback is printed). Input: reactive_unset.in; stderr:
# reactive_unset.err.

# a field holding a self-reference with no previous value (the identity)
translate:
    clicked: False
latin:
    text: latin.text
print("latin:", latin)

# a None its definition doesn't allow
closed : True
view : None if closed else "open"
print("view:", view)

# waiting for a relation's first member: not reported
a fill:
    qty: 0
filled : fill.qty
print("filled:", filled)

# its errors are read: not reported
handled : None if closed else 1
print("handled errors:", len(handledError))

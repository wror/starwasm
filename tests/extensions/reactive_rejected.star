# An update that a None makes fail is rolled back and recorded in xError;
# when nothing reads xError, it is also reported on stderr (else the line
# would seem to do nothing). Input: reactive_rejected.in; stderr:
# reactive_rejected.err.

# a filter whose fallback, its own previous value, doesn't exist yet
phase : "IDLE"
sale : struct(n = 1) if phase == "POS" else sale
print("phase:", phase)

# a field reading a relation with no member yet
a person:
    name: ""
a human:
    name: person.name
    bites: human.bites + (1 if bite.human_id else 0)
print("humans:", [h.name for h in human])

# a None its definition doesn't allow (no `?? None`)
closed : False
view : None if closed else "open"
print("view:", view)

# read xError: then that is how the program is told, and nothing is printed
level : 1
inverse : 10 // level if level else None
print("inverse:", inverse)
print("inverse errors:", len(inverseError))

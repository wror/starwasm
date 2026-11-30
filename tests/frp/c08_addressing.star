# frp: 8.6 direct
# Scalable addressing (8.6): routing bites to their victims by id. In
# Sodium each character filters the merged bites for its own id: N
# comparisons per bite, O(N^2) overall; fixing it needs a custom
# primitive or a tree of switches.
#
# A relation is a keyed collection, and a relation reading another
# routes by key: here each bite has a human_id, and only the member of
# human with that id is updated (a reference, EXTENSIONS.md "References":
# bite has a field named after the relation + "_id"). Whether the
# runtime finds the member in O(1) is an implementation question (it
# currently scans the members); the program says the routing directly.
a person:                     # people arriving (from standard input)
    name: ""
a human:                      # each person, and the bites they got
    name: person.name
    bites: human.bites + (1 if (bite.human_id ?? 0) else 0)   # (?? 0: no bite yet)

print([(h.id, h.name, h.bites) for h in human])

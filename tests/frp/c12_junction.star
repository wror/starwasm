# frp: 12.3 workaround
# Junction or client registry (12.3, listings 12.3 to 12.5): a phone's
# notification area, which applications created at any time register
# with (and deregister from) to push their notifications. Sodium's
# CellJunction keeps a map from client id to each client's cell, updated
# by add() and the returned unlisten(); the output is the combination
# of all the clients' current values. The book notes this is
# imperative: registration is a state change, in sequence.
#
# The applications can't be created at run time (no modules, no
# switch), but the registry itself is a relation: a member per client,
# keyed by its id, which each client updates by sending its member. A
# relation has no delete, so deregistering is a flag. The notification
# area is an observer, as only an observer can read all the members of
# a relation (a definition gets only the current one).
a client:                     # one per registered application
    name: ""
    notification: ""
    active: True

def area(clients):
    return ["%s: %s" % (c.name, c.notification) for c in clients if c.active and c.notification]

print("notifications:", area(client))

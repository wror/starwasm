# frp: 12.3 direct
# Junction or client registry (12.3, listings 12.3 to 12.5): a phone's
# notification area, which applications created at any time register
# with (and deregister from) to push their notifications. Sodium's
# CellJunction keeps a map from client id to each client's cell, updated
# by add() and the returned unlisten(); the output is the combination
# of all the clients' current values. The book notes this is
# imperative: registration is a state change, in sequence.
#
# The applications themselves come from outside (standard input), but
# the registry is a relation triggered by registrations (`a client on register`):
# a member per application, with the id it is given, which notify events
# for that id update (`notify if notify.id == client.id`: a condition
# selects the members an event updates), and which a leave event for it
# deletes (`leave == client.id` selects it, and `del` is True).
# The notification area is a definition over all the members
# (`for c in client`), as CellJunction's combination is.
register:                     # an application registers
    name: ""
    notification: ""
notify:                       # client id's notification changes
    id: 0
    text: ""
leave : 0                     # client id deregisters

a client on register, notify, leave if notify.id == client.id, leave == client.id:
    name: register.name ?? client.name
    notification: register.notification ?? notify.text ?? client.notification
    del: (leave == client.id) ?? False

area : ["%s: %s" % (c.name, c.notification) for c in client if c.notification]

print("notifications:", area)

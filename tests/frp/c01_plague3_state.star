# frp: B.3 workaround
# Plague 3, messy state (appendix B.3): the Connector has four states
# (OFFLINE, CONNECTING, ONLINE, TEARING_DOWN) and five input events
# (requestConnect true/false, connection up, connection failed, a
# client's tear-down acknowledgment); 4 x 5 combinations, plus edge
# cases: the connection completing synchronously, zero clients (skip
# TEARING_DOWN), a client acknowledging synchronously.
#
# Sodium's shape for this: merge the events into one stream and
# accumulate the state with a pure step function (accum, chapter 2.9).
# Here: a merge (`event : connect ?? net ?? ack`, each operand an event
# source) and a self-referencing definition, `conn : step(conn, event)`.
# The edge cases need no code of their own: "synchronous" is two events
# in one input line, applied in the merge's order.
#
# Why a workaround and not direct:
#   - the events must be tagged (kind) to be told apart after the
#     merge, which Sodium's typed streams don't need (map each stream
#     to a constructor first, then merge);
#   - in one transaction only one event gets through a merge (the
#     leftmost), so "synchronous" orderings must be handled by the order
#     of the operands; Sodium's merge takes a function to combine
#     simultaneous events, and so loses none;
#   - step can't read other state without the stale-event problem: if
#     step read a lone variable `clients`, a change of clients alone
#     would re-run step on the last event (the session count is carried
#     by the "up" event instead).
connect:
    kind: "connect"
    on: False
net:
    kind: "net"
    status: "down"            # "up", "failed"
    sessions: 0               # active sessions, once up
ack:
    kind: "ack"

event : connect ?? net ?? ack

def step(c, e):
    c = c ?? struct(phase = "OFFLINE", want = False, status = "down", sessions = 0, pending = 0)
    want, status, sessions, pending = c.want, c.status, c.sessions, c.pending
    if e.kind == "connect":
        want = e.on
        if not want and c.phase == "ONLINE":
            pending = sessions    # tear down each active session
            status = "down"
    elif e.kind == "net":
        status, sessions = e.status, e.sessions
    elif e.kind == "ack":
        pending = max(0, pending - 1)
    if want:
        phase = "ONLINE" if status == "up" else "CONNECTING" if status == "down" else "OFFLINE"
    else:
        phase = "TEARING_DOWN" if pending > 0 else "OFFLINE"
    return struct(phase = phase, want = want, status = status, sessions = sessions, pending = pending)

conn : step(conn if conn else None, event)
phase : conn.phase
print(phase)

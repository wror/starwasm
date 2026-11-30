# frp: 8.5.1 workaround
# defer (8.5.1): a protocol where a timeout sets idle (a message may be
# sent) and also triggers a retry; the retry is gated by idle and must
# see it already set. In Sodium, cell updates are only visible in the
# next transaction (hold's implicit delay), so the retry is deferred to a
# new transaction to see idle true; without defer the gate would block
# it. (The book adds that a threaded style says this more naturally.)
#
# starwasm has no delay: within an update, a definition sees what the
# definitions above it computed in the same update. But idle and send
# depend on each other (a cycle: the send clears idle, the gate reads
# it), so they are one fold, and the retry happens inside the step
# function, after the timeout has set idle: plain sequential code, the
# threaded style the book wishes for, within one transaction.
initiate:
    kind: "initiate"
    msg: ""
timeout:
    kind: "timeout"
ev : initiate ?? timeout

def step(s, e):
    idle, sent, msg = s.idle, s.sent, s.msg
    if e.kind == "initiate":
        msg = e.msg
    else:
        idle = True                       # the timeout sets idle...
    if idle and msg:                      # ...and the retry, gated by idle, sees it
        sent = sent + [msg]
        idle = False
    return struct(idle = idle, sent = sent, msg = msg)

proto : step(proto if proto else struct(idle = True, sent = [], msg = ""), ev)
print("sent:", proto.sent, "| idle:", proto.idle)

# frp: 11.1 workaround
# The dictionary lookup client (11.1, listings 11.1 to 11.3): click Look
# Up to fetch the definition of the word typed; the I/O is an action
# Stream<A> -> Stream<B> whose result arrives in a later transaction,
# errors are values (Optional: "ERROR!"), and IsBusy keeps a busy flag
# (set by the request, cleared by the response) that disables the button
# and shows "Looking up..." meanwhile.
#
# The I/O is the host's: a call is a new member of Define_call (as
# bin/starserve does for gRPC), its result a member of Define_reply or,
# for an error, Define_failure (given here on standard input, as the
# server would). The click is a snapshot of the word (the id pattern of
# c02_translate). busy compares the last call's id with the last
# answer's: no IsBusy module, but the same idea.
word : ""
look_up:
    clicked: False
a Define_reply:               # from the server: the definition
    Define_call_id: 0
    text: ""
a Define_failure:             # from the server: an error
    Define_call_id: 0
    message: ""

# answers: the call id of the latest, and the definition (or ERROR!)
reply_n : Define_reply.Define_call_id ?? 0
fail_n : Define_failure.Define_call_id ?? 0
answered : max(reply_n, fail_n)
definition : (Define_reply.text ?? "") if reply_n >= fail_n else "ERROR!"

# the request: a snapshot of word on a click, unless busy. A plain struct
# (no implicit id), so that a change of word alone doesn't change it;
# n counts requests, which are Define_call's ids. A click while busy is
# ignored, but must still be marked as seen (at): else, when the answer
# clears busy, request is recomputed, finds a click it hasn't handled,
# and sends it, late. (Sodium's gate drops it for good.)
NONE = struct(n = 0, at = 0, word = "")

def on_click(r, click_id, clicked, word, busy):
    if not clicked or click_id == r.at:
        return r                                        # no new click
    if busy:
        return struct(n = r.n, at = click_id, word = r.word)    # seen, ignored
    return struct(n = r.n + 1, at = click_id, word = word)

request : on_click(request if request else NONE, look_up.id, look_up.clicked, word, (request.n if request else 0) > answered)
busy : request.n > answered

# what is sent: changes only with a new request (not when a click is
# merely marked as seen, which changes request too: that would be a call)
sent : struct(n = request.n, word = request.word)
a Define_call:                # each new member is a call (bin/starserve: gRPC)
    word: sent.word
print("call", Define_call[-1].id, repr(Define_call[-1].word)) if Define_call else None

output : "Looking up..." if busy else definition
print("button enabled:", not busy, "| output:", repr(output))

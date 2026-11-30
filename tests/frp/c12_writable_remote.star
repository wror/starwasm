# frp: 12.4 workaround
# Writable remote values (12.4, listings 12.6 to 12.12): a value held by
# a remote back end, shown and edited in a form, kept up to date for
# every client: the client shows <empty> until the back end sends the
# value, sends its edits to the back end, and shows the value when the
# back end echoes it. A lens zooms in on part of a value: the birth date
# is one field remotely and three in the form (year, month, day), each
# edit writing the whole date with that part replaced (the lens's
# setter applied to the current remote value). A Value is a function from
# the stream of local writes to the remote value, composed with map
# (a bijection) and lens.
#
# The back end's value comes in (remote, here from standard input) and
# writes go out (Write_call, as gRPC calls would); the lens is a getter
# (the form shows the parts) and a setter (an edit writes the date with
# a part replaced). There's no Value type to compose: a writable remote
# value can't be packaged (no modules), so the plumbing is per field.
# The write is a definition with a trigger, `write on edit`: computed
# only on an edit, reading the remote value (for the setter) as a
# snapshot, so the echo of a write doesn't write again. The call reads
# sent, a plain value that changes only with a new write (an edit before
# the value is known fires write but writes nothing). Before triggers,
# the echo re-ran the write on the same edit, and the write had to
# remember the edit it applied (see ANALYSIS.md).
remote:                       # from the back end
    known: False
    year: 0
    month: 0
    day: 0
edit:                         # a user edit in the form: which part, and its text
    part: ""
    text: ""

def parse_int(t):
    return int(t) if t.isdigit() else 0

def setter(r, part, v):       # the lens's setter: the date with one part replaced
    return struct(year = v if part == "year" else r.year, month = v if part == "month" else r.month, day = v if part == "day" else r.day)

NO_WRITE = struct(n = 0, date = struct(year = 0, month = 0, day = 0))

def on_edit(w, e, r):
    if not e.part or not r.known:     # not editable until the value is known
        return w
    return struct(n = w.n + 1, date = setter(r, e.part, parse_int(e.text)))

write on edit: on_edit(write if write else NO_WRITE, edit, remote)
sent : write ?? NO_WRITE
a Write_call:
    year: sent.date.year
    month: sent.date.month
    day: sent.date.day
print("write", Write_call[-1].year, Write_call[-1].month, Write_call[-1].day) if Write_call else None

# the lens's getter, and the map to text: the three fields
fields : [str(remote.year), str(remote.month), str(remote.day)] if remote.known else ["<empty>"] * 3
print("birth date fields:", fields, "| editable:", remote.known)

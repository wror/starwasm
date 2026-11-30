# frp: 6.6 gap
# Autocomplete (listing 6.13): look the text up on a server when the
# user stops typing for 100 ms (debounce) or presses Tab, but not if it
# is the same text as last time (calm); show the results in a pop-up
# (not if the server just echoes the text), hidden by Esc, Enter or
# picking a city; Enter or a pick looks the city's details up.
#
# What carries over:
#   - calm is free: a computed variable changes only if its value
#     differs, so query below never repeats a lookup.
#   - Lookups are outgoing events. With bin/starserve they would be gRPC
#     calls: a relation Lookup_call (each new member is a call) and the
#     reply relation Lookup_reply (here given on standard input, as the
#     server would).
# The gap is time: there is no clock and no timer, so debounce can't be
# written. The host has to send the "idle" event itself (idle below);
# the program can only react to it. RxJS's debounce(100), Sodium's
# periodic timers (chapter 9) have no equivalent.
key:                          # a key press, and the field's text after it
    code: 0                   # 9 Tab, 13 Enter, 27 Esc, else typing
    text: ""
idle:                         # from the host: no key for 100 ms (debounce)
    n: 0
picked:                       # a city picked in the pop-up
    city: ""
a Lookup_reply:               # from the server (here: standard input)
    q: ""
    items: [""]
a Details_reply:
    city: ""
    info: ""

ev : key ?? picked ?? idle
text : ev.text if ev == key else (ev.city if ev == picked else (text if text else ""))

# what to look up: the text when idle or on Tab, calmed
query : text if (ev == idle or (ev == key and ev.code == 9)) and text else (query if query else "")
a Lookup_call:
    q: query
print("lookup", repr(Lookup_call[-1].q)) if Lookup_call else None

# the pop-up: the last reply's items, unless the server echoes the query;
# hidden by Esc, Enter or a pick
def shown(items, q):
    return [] if len(items) == 1 and items[0] in ("", "%s", q) else items

hide : (ev == key and ev.code in (13, 27)) or ev == picked
popup : [] if hide else shown(Lookup_reply.items, Lookup_reply.q)
print("popup:", popup)

# Enter or a pick: look the city's details up
entered : ev.city if ev == picked else (text if ev == key and ev.code == 13 else (entered if entered else ""))
a Details_call:
    city: entered
print("details lookup", repr(Details_call[-1].city)) if Details_call else None
print("info:", Details_reply[-1].city, Details_reply[-1].info) if Details_reply else None

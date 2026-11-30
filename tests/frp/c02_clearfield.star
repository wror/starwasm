# frp: 2.1 workaround
# clearfield (listing 2.1): a text field and a Clear button; Sodium maps
# the button's click stream to a stream of "" (sClearIt =
# clear.sClicked.map(u -> "")) and feeds it to the field, whose text is
# what the user types or the last clear.
#
# There are no streams: an event is the change of a lone variable (here
# clear, a struct block, whose implicit id makes every click a new value).
# The map, though, can't be a plain definition: `cleared : ""` (from a
# click) is "" every time, and a computed variable counts as changed only
# if its value differs, so a click that maps to the same value as the
# last one isn't an event at all. naive below never clears: its first
# clear maps to "", which it already was. The workaround is to map to a
# struct block, whose implicit id differs each time (cleared), and to
# merge structs.
typed:                        # the user's typing (each edit an event)
    text: "Hello"
clear:                        # the Clear button
    clicked: True

# naive: map the click to "", and merge strings
naive_typed : typed.text
naive_cleared : "" if clear.clicked else ""
naive : naive_typed ?? naive_cleared
print("naive:", repr(naive))

# the workaround: map the click to a struct (sClearIt), merge structs
cleared:
    text: "" if clear.clicked else ""
text : typed ?? cleared       # STextField's text: typing or clearing
print("text:", repr(text.text))

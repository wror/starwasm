# frp: 2.8 workaround
# translate (listing 2.6): the user types, and the text is captured,
# translated into mock Latin, only when Translate is clicked:
# translate.sClicked.snapshot(english.text, ...).hold("").
#
# snapshot reads a cell without depending on it. In starwasm every read
# is a dependency: a definition reading english is recomputed whenever
# the user types (live, below: that's the book's label example, not
# this one). The workaround: remember the id of the click last
# translated, and translate only when the click's id differs from it;
# when only english changed, keep the previous translation. That reads
# the block's own previous value (a self-reference), and it relies on
# the click being a struct with an id. (The `if latin.text else ""`: on
# the first run latin.text is the identity, which, with contagious None,
# would leave latin silently unset, and nothing reading it would run.)
english : "I like FRP"
translate:
    clicked: False

def latin_of(t):
    return " ".join([w + "us" for w in t.strip().split(" ")])

live : latin_of(english)      # what every read gives: not a snapshot
latin:
    click: translate.id
    text: latin_of(english) if translate.clicked and translate.id != latin.click else (latin.text if latin.text else "")
print("latin:", repr(latin.text), "| live:", live)

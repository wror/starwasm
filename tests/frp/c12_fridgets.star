# frp: 12.7 gap
# An FRP-based GUI system (12.7, Fridgets): every widget is a function
# from size, mouse, keyboard, focus and an id supply (12.6) to a
# drawable, a desired size and focus requests; FrButton, FrTextField,
# FrFlow (layout) and FrView compose them into a form with text fields
# and buttons, focus moving on click, keys going to the focused field.
# The book's point is that this composes better than object-oriented
# widgets.
#
# That composition is what starwasm can't do: no reactive module can be
# written once and instantiated per widget, or combined into a layout,
# so the widgets become data (a list) and the whole GUI one fold, which
# is the object-oriented toolkit's event loop, not Fridgets. (starwasm's
# own GUI is HTML: bin/starserve renders templates from the reactive
# variables and posts forms back as inputs, outside the program.)
# Layout: widgets stacked, each 20 high; a click focuses what it hits.
event:
    kind: "none"              # "click" (at y) or "key" (a character)
    y: 0
    key: ""

WIDGETS = [struct(id = 1, kind = "text", label = "name"), struct(id = 2, kind = "text", label = "email"), struct(id = 3, kind = "button", label = "OK")]
HEIGHT = 20

def hit(y):
    i = y // HEIGHT
    return WIDGETS[i].id if i >= 0 and i < len(WIDGETS) else 0

def step(g, e):
    if e.kind == "click":
        w = hit(e.y)
        if w == 3:            # the button: submit
            return struct(focus = g.focus, text = g.text, submitted = g.submitted + [dict(g.text)])
        return struct(focus = w, text = g.text, submitted = g.submitted)
    if e.kind == "key" and g.focus in (1, 2):
        t = dict(g.text)
        t[g.focus] = t.get(g.focus, "") + e.key
        return struct(focus = g.focus, text = t, submitted = g.submitted)
    return g

gui : step(gui if gui else struct(focus = 0, text = {}, submitted = []), event)
print("focus:", gui.focus, "| fields:", [gui.text.get(1, ""), gui.text.get(2, "")])
print("submitted:", gui.submitted[-1]) if gui.submitted else None

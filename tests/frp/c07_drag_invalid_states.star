# frp: 7.8 direct
# Removing invalid states (7.8, listings 7.11 and 7.12): drag the cat
# and dog shapes. Without flatMapLatest, a "dragging" cell is null when
# not dragging, and the mouse-move logic must check it ("Careful! Make
# sure you're dragging!"). With flatMapLatest (switch), the mouse-move
# logic is created on mouse-down over a shape and destroyed on mouse-up
# (takeUntil): it exists only while dragging, so it can assume it is.
#
# Here the drag logic is a component, instantiated while a shape is
# held (`dr while held ?? False: drag(...)`): it exists only while
# dragging, begins fresh on each mouse-down over a shape, and needs no
# "am I dragging?" check, as with flatMapLatest. Released, it ends; the
# document takes what it was just before the release (a forward
# reference, as Sodium's hold of the dragged document). Before
# conditional instances, the drag was a fold in which "not dragging" was
# always a representable state, checked by every case (see ANALYSIS.md).
mouse:                        # kind: "down", "move" or "up"
    kind: "move"
    x: 0
    y: 0

def find(doc, x, y):
    for s in doc:
        if x >= s.x and x < s.x + s.w and y >= s.y and y < s.y + s.h:
            return s.id
    return ""

def shift(doc, id, dx, dy):
    return [struct(id = s.id, x = s.x + dx, y = s.y + dy, w = s.w, h = s.h) if s.id == id else s for s in doc]

DOC = [struct(id = "cat", x = 50, y = 50, w = 70, h = 80), struct(id = "dog", x = 150, y = 60, w = 80, h = 70)]

# the document: on a release, what the drag made of it (dr: below, as it
# was before the release)
NO_DRAG = struct(id = "", doc = [])
released on mouse: (dr ?? NO_DRAG).doc if mouse.kind == "up" and (dr ?? NO_DRAG).id else None
doc : released ?? DOC

# a press on a shape grabs it; a release lets it go
grab on mouse: struct(id = find(doc, mouse.x, mouse.y), x0 = mouse.x, y0 = mouse.y) if mouse.kind == "down" else None
held on mouse: (mouse.kind == "down" and find(doc, mouse.x, mouse.y) != "") if mouse.kind in ("down", "up") else None

def drag(mouse, base, id, x0, y0):
    """The drag of shape id, grabbed at (x0, y0): it exists only while
    dragging, so it can assume it is."""
    moved on mouse: shift(base, id, mouse.x - x0, mouse.y - y0) if mouse.kind == "move" else None
    return struct(id = id ?? "", doc = moved ?? base)

dr while held ?? False: drag(mouse, doc, grab.id, grab.x0, grab.y0)
d : dr ?? NO_DRAG
shown : d.doc if d.id else doc
dragging : d.id
print("doc:", ["%s@%d,%d" % (s.id, s.x, s.y) for s in shown], "| dragging:", repr(dragging))

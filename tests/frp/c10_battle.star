# frp: 10.3 direct
# Battle of the paradigms (10.1 to 10.3): drag-and-drop of polygons in a
# document, written as a classic state machine, FRP (switchS between a
# stream of document updates while dragging and never), and actors. Then
# two features: Shift gives axis lock (10.2: the drag moves along the
# axis of the larger movement only), and pressing or releasing Shift
# moves the dragged element at once, without a mouse move (10.3), which
# took FRP an Operational.updates of a lift, or two snapshots merged.
#
# Here, as FRP's switch, the drag is a conditional instance
# (`dr while held ?? False: drag(...)`): it exists only while an element
# is held, so it has no "am I dragging?" check (see
# c07_drag_invalid_states). The document shown is a lift of the drag and
# the Shift state, so 10.3 needs nothing: a change of shift recomputes it.
# On mouse-up, the document takes what was shown just before (a forward
# reference to shown), axis lock included. Before conditional instances,
# the drag was a fold over the mouse events with the classic shape's
# check, and the fold had to read shift itself to commit with the lock
# (see ANALYSIS.md).
mouse:
    kind: "move"              # "down", "move", "up"
    x: 0
    y: 0
shift : False                 # axis lock while held

DOC = [struct(id = "tri", x = 10, y = 10, w = 20, h = 20), struct(id = "hex", x = 60, y = 10, w = 20, h = 20)]
NO_DRAG = struct(id = "", dx = 0, dy = 0)

def find(doc, x, y):
    for e in doc:
        if x >= e.x and x < e.x + e.w and y >= e.y and y < e.y + e.h:
            return e.id
    return ""

def translate(doc, id, dx, dy, lock):
    if lock:
        dx, dy = (dx, 0) if abs(dx) >= abs(dy) else (0, dy)
    return [struct(id = e.id, x = e.x + dx, y = e.y + dy, w = e.w, h = e.h) if e.id == id else e for e in doc]

# the document: on a release, what was shown (shown, dr: below, as they
# were before the release)
released on mouse: shown if mouse.kind == "up" and (dr ?? NO_DRAG).id else None
doc : released ?? DOC

# a press on an element grabs it; a release lets it go
grab on mouse: struct(id = find(doc, mouse.x, mouse.y), x0 = mouse.x, y0 = mouse.y) if mouse.kind == "down" else None
held on mouse: (mouse.kind == "down" and find(doc, mouse.x, mouse.y) != "") if mouse.kind in ("down", "up") else None

def drag(mouse, id, x0, y0):
    """The drag of element id, grabbed at (x0, y0): it exists only while
    dragging, so it can assume it is."""
    at on mouse: struct(x = mouse.x, y = mouse.y) if mouse.kind == "move" else None
    return struct(id = id ?? "", dx = (at.x ?? x0) - x0, dy = (at.y ?? y0) - y0)

dr while held ?? False: drag(mouse, grab.id, grab.x0 ?? 0, grab.y0 ?? 0)
d : dr ?? NO_DRAG

# the document as shown: the dragged element moved (with the lock)
shown : translate(doc, d.id, d.dx, d.dy, shift) if d.id else doc

print("doc:", ["%s@%d,%d" % (e.id, e.x, e.y) for e in shown], "| dragging:", repr(d.id), "| lock:", shift)

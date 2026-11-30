# frp: 10.3 workaround
# Battle of the paradigms (10.1 to 10.3): drag-and-drop of polygons in a
# document, written as a classic state machine, FRP (switchS between a
# stream of document updates while dragging and never), and actors. Then
# two features: Shift gives axis lock (10.2: the drag moves along the
# axis of the larger movement only), and pressing or releasing Shift
# moves the dragged element at once, without a mouse move (10.3), which
# took FRP an Operational.updates of a lift, or two snapshots merged.
#
# Here the drag is a fold over the mouse events (the classic shape,
# with its "am I dragging?" check: see c07_drag_invalid_states), but the
# document shown is a lift of the drag and the Shift state, so 10.3
# needs nothing: a change of shift recomputes it. On mouse-up the fold
# commits the element where it was shown, which needs the lock, so the
# fold reads shift too (the committed document can't be a separate
# definition: it would read shown, which reads the fold, a cycle). The
# fold is triggered by the mouse only (`drag on mouse`), so its read of
# shift is a snapshot. Before triggers, a Shift change re-ran the fold on
# the last mouse event, which was only safe because every branch of step
# happened to be idempotent (see ANALYSIS.md).
mouse:
    kind: "move"              # "down", "move", "up"
    x: 0
    y: 0
shift : False                 # axis lock while held

DOC = [struct(id = "tri", x = 10, y = 10, w = 20, h = 20), struct(id = "hex", x = 60, y = 10, w = 20, h = 20)]

def find(doc, x, y):
    for e in doc:
        if x >= e.x and x < e.x + e.w and y >= e.y and y < e.y + e.h:
            return e.id
    return ""

def translate(doc, id, dx, dy, lock):
    if lock:
        dx, dy = (dx, 0) if abs(dx) >= abs(dy) else (0, dy)
    return [struct(id = e.id, x = e.x + dx, y = e.y + dy, w = e.w, h = e.h) if e.id == id else e for e in doc]

def step(d, m, lock):
    if m.kind == "down":
        return struct(doc = d.doc, id = find(d.doc, m.x, m.y), x0 = m.x, y0 = m.y, x = m.x, y = m.y)
    if d.id == "":            # not dragging
        return d
    if m.kind == "up":        # commit where it's shown
        return struct(doc = translate(d.doc, d.id, d.x - d.x0, d.y - d.y0, lock), id = "", x0 = 0, y0 = 0, x = 0, y = 0)
    return struct(doc = d.doc, id = d.id, x0 = d.x0, y0 = d.y0, x = m.x, y = m.y)

D0 = struct(doc = DOC, id = "", x0 = 0, y0 = 0, x = 0, y = 0)
drag on mouse: step(drag if drag else D0, mouse, shift)
d : drag ?? D0

# the document as shown: the drag's document with the element moved
shown : translate(d.doc, d.id, d.x - d.x0, d.y - d.y0, shift) if d.id else d.doc

print("doc:", ["%s@%d,%d" % (e.id, e.x, e.y) for e in shown], "| dragging:", repr(d.id), "| lock:", shift)

# frp: 13.5 workaround
# Refactoring (13.2 to 13.5): drag-and-drop where the element floats
# under the mouse while dragged (13.3) and moves when dropped, then a
# bug fix (13.4): a click shouldn't move the element, so a drag starts
# only once the mouse has moved 5 pixels from where it was pressed (a
# "pending" phase). Then the refactoring (13.5): in FRP, draw circles
# around groups of statements and make each a module (DragPending,
# Dragging, DrawFloating), its incoming arrows constructor arguments and
# its outgoing arrows fields: "refactoring is a breeze".
#
# The statements can't become separate reactive definitions here: the
# document depends on the drop, the drop on the drag, the drag on the
# pending phase, and the pending phase on the document (to find the
# element pressed): a cycle, which Sodium closes with a CellLoop and
# starwasm can only close through one variable's self-reference. So the
# state stays one fold, and the refactoring is into functions (pending,
# dragging, floating below), which is the traditional refactoring of
# figure 13.7, not the FRP one of figure 13.8. Only the floating element
# (read-only, downstream of the fold) can be a definition of its own.
mouse:
    kind: "none"              # "down", "move", "up"
    x: 0
    y: 0

DOC = [struct(id = "box", x = 10, y = 10, w = 20, h = 20)]
THRESHOLD = 5

def find(doc, x, y):
    for e in doc:
        if x >= e.x and x < e.x + e.w and y >= e.y and y < e.y + e.h:
            return e
    return struct(id = "", x = 0, y = 0, w = 0, h = 0)

def moved(e, dx, dy):
    return struct(id = e.id, x = e.x + dx, y = e.y + dy, w = e.w, h = e.h)

# DragPending: pressed on an element, not moved far enough yet
def pending(s, m):
    if m.kind == "down":
        e = find(s.doc, m.x, m.y)
        return struct(doc = s.doc, phase = "pending" if e.id else "idle", elt = e, x0 = m.x, y0 = m.y, x = m.x, y = m.y)
    if m.kind == "move" and abs(m.x - s.x0) + abs(m.y - s.y0) >= THRESHOLD:
        return struct(doc = s.doc, phase = "dragging", elt = s.elt, x0 = s.x0, y0 = s.y0, x = m.x, y = m.y)
    if m.kind == "up":
        return struct(doc = s.doc, phase = "idle", elt = s.elt, x0 = 0, y0 = 0, x = 0, y = 0)
    return s

# Dragging: follow the mouse; drop moves the element in the document
def dragging(s, m):
    if m.kind == "move":
        return struct(doc = s.doc, phase = "dragging", elt = s.elt, x0 = s.x0, y0 = s.y0, x = m.x, y = m.y)
    if m.kind == "up":
        e = moved(s.elt, m.x - s.x0, m.y - s.y0)
        doc = [e if d.id == e.id else d for d in s.doc]
        return struct(doc = doc, phase = "idle", elt = e, x0 = 0, y0 = 0, x = 0, y = 0)
    return s

def step(s, m):
    return dragging(s, m) if s.phase == "dragging" else pending(s, m)

drag : step(drag if drag else struct(doc = DOC, phase = "idle", elt = find([], 0, 0), x0 = 0, y0 = 0, x = 0, y = 0), mouse)

# DrawFloating: downstream of the fold, so it can be a definition
floating : moved(drag.elt, drag.x - drag.x0, drag.y - drag.y0) if drag.phase == "dragging" else struct(id = "", x = 0, y = 0, w = 0, h = 0)

print("doc:", ["%s@%d,%d" % (e.id, e.x, e.y) for e in drag.doc], "| phase:", drag.phase, "| floating:", "%s@%d,%d" % (floating.id, floating.x, floating.y) if floating.id else "-")

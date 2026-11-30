# frp: 7.8 gap
# Removing invalid states (7.8, listings 7.11 and 7.12): drag the cat
# and dog shapes. Without flatMapLatest, a "dragging" cell is null when
# not dragging, and the mouse-move logic must check it ("Careful! Make
# sure you're dragging!"). With flatMapLatest (switch), the mouse-move
# logic is created on mouse-down over a shape and destroyed on mouse-up
# (takeUntil): it exists only while dragging, so it can assume it is.
#
# starwasm can do the first, not the second: logic can't be created on
# an event. The drag is a fold over the merged mouse events, and the
# state "not dragging" (shape "") is always representable: every case
# has to check it, as listing 7.11 does.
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

def step(st, m):
    if m.kind == "down":
        hit = find(st.doc, m.x, m.y)
        return struct(doc = st.doc, base = st.doc, shape = hit, x0 = m.x, y0 = m.y)
    if m.kind == "up":
        return struct(doc = st.doc, base = st.doc, shape = "", x0 = 0, y0 = 0)
    if st.shape == "":        # "Careful! Make sure you're dragging!"
        return st
    return struct(doc = shift(st.base, st.shape, m.x - st.x0, m.y - st.y0), base = st.base, shape = st.shape, x0 = st.x0, y0 = st.y0)

DOC = [struct(id = "cat", x = 50, y = 50, w = 70, h = 80), struct(id = "dog", x = 150, y = 60, w = 80, h = 70)]
st : step(st if st else struct(doc = DOC, base = DOC, shape = "", x0 = 0, y0 = 0), mouse)
print("doc:", ["%s@%d,%d" % (s.id, s.x, s.y) for s in st.doc], "| dragging:", repr(st.shape))

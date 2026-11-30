# frp: 5.3 gap
# Lack of compositionality illustrated (5.3): the drawing program's
# cursor (arrow while anything is selected, else crosshair), kept from
# selection and deselection events. One click on the octagon, while the
# triangle is selected, gives a deselect and a select in one
# transaction. Sodium keeps both, in an order chosen locally:
# sSelected.merge(sDeselected, (s, d) -> s.append(d)).
#
# Translated directly (merge the two streams, fold them into the set of
# selected items), starwasm's merge keeps only the leftmost event: the
# deselect of the triangle is lost, and the triangle stays selected
# forever. There's no flicker (observers run once per transaction), but
# the state is wrong, and no local choice can fix it, which is the
# chapter's point about merge and compositionality. (c02_merge_simultaneous
# shows the workaround: compute both changes from the click.)
click : ""

prev:                         # what was selected before this click
    item: prev.now if prev.now else ""
    now: click
selected_ev:
    kind: "select"
    item: click
deselected_ev:
    kind: "deselect"
    item: prev.item

change : selected_ev ?? deselected_ev     # Sodium: merge(..., append)

def apply(items, c):
    if c.item == "":
        return items
    if c.kind == "select":
        return sorted(set(items + [c.item]))
    return [i for i in items if i != c.item]

items : apply(items if items else [], change)
print("selected:", items, "| cursor:", "arrow" if items else "crosshair")

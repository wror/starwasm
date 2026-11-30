# frp: 2.6.1 gap
# Simultaneous events (2.6.1): one click on the octagon, while the
# triangle is selected, gives two events in one transaction, a deselect
# and a select, both derived from the click. Sodium's merge takes a
# function that combines simultaneous events, s1.merge(s2, f), so
# nothing is lost (orElse is merge with f = (l, r) -> l).
#
# starwasm's merge is orElse only: in one transaction it passes the
# leftmost operand that changed, and the other is dropped. Below, the
# merged stream of selection changes loses the select. The workaround is
# not to split the click in the first place: compute both changes from
# it in one definition (changes), which is what a combining function
# would have produced. (deselect is unset until the first click: its
# item is its own previous next, which doesn't exist on the first run;
# c02_merge_simultaneous.err says so.)
click : ""                    # what was clicked ("" for empty space)
selected : click              # the selection is the last thing clicked

deselect:                     # selected.prev was deselected
    item: deselect.next
    next: click
select:
    item: click

merged : deselect ?? select   # Sodium: deselect.merge(select, f)
print("merged:", merged.item)

changes : [c for c in [("deselect", deselect.item), ("select", click)] if c[1]]
print("changes:", changes)

# frp: 6.3 workaround
# Select cat or dog, then OK (listings 6.4 to 6.7, in RxJS, Kefir.js and
# Flapjax): clicking a polygon selects it (cat by default); OK alerts
# the selection. RxJS: a BehaviorSubject("cat") fed by sSelected (hold),
# and sOK.withLatestFrom(selected); Kefir: toProperty; Flapjax:
# startsWith and snapshotE.
#
# selected is a filter on the clicks (a click on neither shape keeps the
# selection): direct. The alert on OK is a snapshot of selected: an
# observer reading both would alert whenever the selection changed, so
# the alert is a value recomputed only when OK's id differs from the one
# last alerted (the c02_translate pattern), with a flag saying whether
# this update is the OK (a change of selected recomputes the block too).
# The flag must read selected too (`and selected != ""`, always true):
# with partial updates, a field reading only ok would keep its old value,
# True, when only selected changed.
SHAPES = [("cat", (48, 54, 123, 134)), ("dog", (154, 58, 237, 130))]   # bounding boxes

def hit(x, y):
    for name, box in SHAPES:
        if x >= box[0] and x <= box[2] and y >= box[1] and y <= box[3]:
            return name
    return ""

mouse_down:
    x: 0
    y: 0
ok:
    clicked: False
hit_name : hit(mouse_down.x, mouse_down.y)
selected : hit_name if hit_name else (selected if selected else "cat")
print("drawn, selected:", selected)
alert:
    at: ok.id
    fresh: ok.clicked and ok.id != alert.at and selected != ""
    text: "You selected " + selected if ok.clicked and ok.id != alert.at else (alert.text if alert.text else "")
print("alert:", alert.text) if alert.fresh else None

# frp: 2.7 workaround
# redgreen (listing 2.5): Red and Green buttons, mapped to "red" and
# "green", merged, and held: color = sRed.orElse(sGreen).hold("").
#
# A merge of struct-mapped clicks is already held: it keeps the last
# event's value. What differs is hold's initial value: on the first run
# a merge is plain `??`, the first operand's value, so the mapped
# events need a value meaning "no click yet" (clicked: False) for the
# initial "" to come out.
red:
    clicked: False
green:
    clicked: False
s_red:
    color: "red" if red.clicked else ""
s_green:
    color: "green" if green.clicked else ""
color : s_red ?? s_green      # sColor.hold("")
print("label:", repr(color.color))

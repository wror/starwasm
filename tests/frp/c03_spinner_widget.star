# frp: 3.1 gap
# SSpinner (listing 3.1): the spinner as a standalone widget, a class
# that any program can instantiate, here twice. Its text field is set by
# the user's typing or by + and - (a StreamLoop: the new text is the
# current value, parsed from the text, plus the delta), and its value is
# the text parsed as an integer.
#
# One spinner is easy: merge typing and the deltas, and fold them into
# the text with a pure step function (a self-reference). The gap is the
# widget: reactive variables are defined only at the top level of the
# main file, functions can't refer to them, and a loaded module can't
# define any. So there is no way to package this logic and make two of
# it: the second spinner is a copy of the first, with every name
# renamed. (The step function can be shared: it's plain code.)
def step(text, ev):
    if ev.kind == "typed":
        return ev.text
    return str(parse_int(text) + ev.d)

def parse_int(t):
    return int(t) if t.lstrip("-").isdigit() else 0

# spinner 1
typed1:
    kind: "typed"
    text: "1"
plus1:
    kind: "delta"
    d: 1
minus1:
    kind: "delta"
    d: -1
ev1 : typed1 ?? plus1 ?? minus1
text1 : step(text1 if text1 else "1", ev1)
value1 : parse_int(text1)

# spinner 2: the same, renamed
typed2:
    kind: "typed"
    text: "10"
plus2:
    kind: "delta"
    d: 1
minus2:
    kind: "delta"
    d: -1
ev2 : typed2 ?? plus2 ?? minus2
text2 : step(text2 if text2 else "10", ev2)
value2 : parse_int(text2)

print("spinner 1:", value1, "| spinner 2:", value2)

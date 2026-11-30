# frp: 11.4 workaround
# Unit testing FRP code (11.4): the chapter 4 Keypad, tested by sending
# keys into its input streams and sampling its value (17 after 1, 7),
# with its beep stream held into a cell to check it fired. FRP has no
# implicit state, so modules are testable by construction.
#
# A starwasm program is tested the same way, as a whole: input lines in,
# observers' output compared (every test in this directory works so).
# But a part can't be tested alone, as there are no modules (chapter
# 3): what can be unit-tested is the pure step function, as plain code,
# which the test below also does (assert_eq on key_step), leaving the
# reactive wiring to whole-program tests.
def key_step(k, key):
    if key == "C":
        return struct(value = 0, beeps = k.beeps + 1)
    x10 = k.value * 10
    if x10 >= 1000:
        return struct(value = k.value, beeps = k.beeps)
    return struct(value = x10 + int(key), beeps = k.beeps + 1)

# the pure function, tested directly (at load time)
def assert_eq(what, got, want):
    if got != want:
        fail("%s: got %r, want %r" % (what, got, want))

K0 = struct(value = 0, beeps = 0)
assert_eq("1 then 7", key_step(key_step(K0, "1"), "7").value, 17)
assert_eq("a fourth digit doesn't beep", key_step(struct(value = 123, beeps = 3), "4"), struct(value = 123, beeps = 3))

# the reactive keypad, tested through input lines and printed output
keypad:
    key: ""
kp : key_step(kp if kp else K0, keypad.key) if keypad.key else (kp if kp else K0)
print("value", kp.value, "beeps", kp.beeps)

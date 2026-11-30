# frp: 2.12 gap
# never and constant (2.5.2, 2.12): a stream that never fires, and a cell
# whose value never changes (equivalent to holding never). STextField(s,
# init) has a stream to set the text; STextField(init) passes never.
#
# A constant is any non-reactive value (DOZEN below): direct. But there
# is no never: a reactive variable that reads no other is a source, and
# standard input can set it, even when its definition is a constant
# expression (`never : DOZEN + 0`). So a stream that can't fire exists
# only by convention (a source that nothing sends to). Below, the field
# "without a programmatic input" merges with never, and an input line
# sets never anyway, which changes the field.
DOZEN = 12
typed : "init"
never : DOZEN + 0             # meant never to fire
field : typed ?? never
print("field:", field, "| dozen:", DOZEN)

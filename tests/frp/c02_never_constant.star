# frp: 2.12 direct
# never and constant (2.5.2, 2.12): a stream that never fires, and a cell
# whose value never changes (equivalent to holding never). STextField(s,
# init) has a stream to set the text; STextField(init) passes never.
#
# A constant is any non-reactive value (DOZEN below), or, as a reactive
# variable, a hold of never (`dozen : never ?? DOZEN`: computed, so
# standard input can't set it). never is the lone reactive variable that
# never fires, there when the program reads it (EXTENSIONS.md, "Never"):
# below, the field "without a programmatic input" merges with never, and
# an input line can't set never. Before never, a stream that can't fire
# existed only by convention (a source that nothing sends to), and an
# input line could set it.
DOZEN = 12
typed : "init"
field : typed ?? never
dozen : never ?? DOZEN
print("field:", field, "| dozen:", dozen)

# never: the lone reactive variable that never fires (EXTENSIONS.md,
# "Never"), there when the program reads it and doesn't define it. As a
# merge's operand it never wins; holding it is a constant that standard
# input can't set (it is computed); as a trigger it never fires; and
# standard input can't set never itself.
DOZEN = 12
typed : "init"
field : typed ?? never        # a text field's input, merged with none
dozen : never ?? DOZEN        # a constant (Sodium: hold of never)
late on never: "fired"        # never computed
print("field:", field, "| dozen:", dozen, "|", late ?? "never fired")

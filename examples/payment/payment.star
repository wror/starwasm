# Payments, made with one of two forms (EXTENSIONS.md, "Serving reactive
# programs"):
#
#     bin/starserve examples/payment/payment.star    # then open http://localhost:8080/
#
# index.html shows the form for the way of paying that `method` names:
# `<div $if="method" $else="card.html bank.html"/>` includes card.html
# when it is "card", bank.html when it is "bank" (template/README.md, "$if
# with alternatives"). The buttons above it post to /method.
#
# Both forms post to /payment_request, which nothing here defines: it is an
# implicit relation, typed by the two forms (node host/typecheck.mjs
# --forms=examples/payment examples/payment/payment.star):
#
#     payment_request: list[struct[id: int, method: str, amount: float,
#         card: str | None, iban: str | None, reference: str | None, time: str]]
#
# A field only one of the forms has (card; iban and reference) is `| None`:
# a member made with the other form doesn't have it. So the program reads
# it only before a ??, saying what it takes instead; the checker reports a
# read anywhere else ("payment_request.iban is read other than before a
# ??, but a member may not have it"), as the update would fail.
# (A member without the field still prints the error of reading it on
# stderr, as any None that ?? replaces: EXTENSIONS.md, "Contagious None".)

method : "card"    # which form the page shows (one for everyone)

a payment:
    method: payment_request.method          # each form's hidden field says which it is
    amount: payment_request.amount
    account: payment_request.card ?? payment_request.iban ?? "?"
    reference: payment_request.reference ?? "-"   # (bank.html's may be empty: "")
    at: payment_request.time

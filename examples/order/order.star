# An order book served over HTTP (EXTENSIONS.md, "Serving reactive programs"):
#
#     bin/starserve examples/order/order.star      # then open http://localhost:8080/
#
# The pages are index.html (the orders), new.html and edit.html?order=<id>;
# their forms post to /order_request, a relation that reads no other
# reactive variable. A request without an id is a new one; one with an id
# replaces that request, and so updates that order.

# order_request is defined by the forms that post to it (new.html and
# edit.html): it is an implicit relation, whose fields and their types
# are the forms' (symbol: str, qty: int, price: float), and `time`, which
# the server fills in. `node host/typecheck.mjs --forms=examples/order
# examples/order/order.star` checks the program with those types.
#
# The forms check each field (required, min="1"), and so does the server,
# which sends a form back with what was typed and what is wrong. What
# involves several fields is the program's to check: an update that fails
# (here, with fail()) isn't applied, and its message is the form's error.
# A request with `cancel` deletes its order (edit.html's second form).

def checked(qty, price):
    if qty * price > 1000000:
        fail("an order's value (qty × price) is at most 1,000,000")
    return qty

an order:
    clordid: str(order_request.id)
    symbol: order_request.symbol
    qty: checked(order_request.qty, order_request.price)
    price: order_request.price
    lastupdate: order_request.time
    version: order.version + 1
    del: (order_request.cancel ?? "") == "yes"

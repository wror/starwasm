# forms: tests/types/err_forms
# What forms post must fit: forms that disagree on a field, a field read
# that no form sends, a block whose fields aren't what the form sends.

an order:
    symbol: order_request.symbol
    note: order_request.note

a fill:
    qty: 1
    side: "buy"

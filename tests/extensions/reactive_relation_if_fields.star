# A relation's condition names the fields of its block unqualified:
# `clordid` is order.clordid, the member's (compiler/resolve.star,
# resolve_fields). A report for no order's clordid does nothing.

new:
    clordid: ""
    quantity: 0
execution_report:
    clordid: ""
    lastqty: 0
an order on new, execution_report if clordid == execution_report.clordid:
    clordid: new.clordid ?? order.clordid
    filled: order.filled + (execution_report.lastqty ?? 0)

print([(o.clordid, o.filled) for o in order])

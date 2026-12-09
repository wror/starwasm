# In a relation's definition, another relation reads as its member for the
# update: the one whose <name>_id (else id) is the update's key. With no
# such member (none matches, or the relation is empty) it reads as None,
# which `??` can replace; a field left None holds the member back, and
# <name>Error says why. A relation that reads no reactive variable (fill)
# only declares it: it starts empty.
a fill:
    qty: 0

an order:
    qty: request.qty ?? order.qty
    executed: order.executed + (fill.qty ?? 0)

# An update in which a definition is None where it doesn't say `?? None`
# fails as a whole: were the shipment defined without a condition, a request
# (which changes order, which it reads) would be rejected while there is no
# fill. Deleting the member while there is none waits instead (`del`:
# True deletes it, before its None fields count): no member until there is
# a fill. Its key is the fill's shipment_id (a reference).
a shipment:
    qty: fill.qty
    of: order.qty
    del: (fill.qty ?? 0) <= 0

print("fills", fill)
print("orders", order)
print("shipments", shipment)
print("shipment errors", [(e.shipment_id, e.field, e.trigger, provenance(e.value)[0][:2]) for e in shipmentError])

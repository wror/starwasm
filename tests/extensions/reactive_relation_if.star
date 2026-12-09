# Conditions in a relation's head (`a name on t if c1, c2:`): one that
# mentions a trigger selects the members its event updates (none: the
# event does nothing, it never makes a member); one that mentions another
# relation chooses which of its members is read (a join). Ids can be any
# value: a block with a field id keys its members by it (upsert by name).
a price:                       # from standard input
    sku: ""
    amount: 0
item:                          # an event: items into stock
    name: ""
    sku: ""
    qty: 0
sale:                          # an event: a sale from the stock of a name
    name: ""
    qty: 0
    minprice: 0

# an item adds to the stock with its name, or makes it (its id is its
# name); a sale updates the stock with its name, if its price is high
# enough, else nothing; a stock reads the price with its sku
a stock on item, sale if sale.name == stock.name and sale.minprice < price.amount, price.sku == stock.sku:
    id: item.name ?? stock.name
    name: item.name ?? stock.name
    sku: item.sku ?? stock.sku
    total: stock.total + (item.qty ?? 0) - (sale.qty ?? 0)
    value: stock.total * (price.amount ?? 0)

print("stock", [(s.id, s.total, s.value) for s in stock])

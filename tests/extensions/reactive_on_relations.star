# A relation with two relation triggers (EXTENSIONS.md, "Triggers"): in
# the member made for one's event, the other reads as None (not as its
# member with the key), in the member's own id too, which picks it. So
# card and bank, whose ids both count from 1, each make their own
# payment; and a field template takes the fields of whichever fired.

a payment on card, bank:
    id: ("card-%d" % card.id) ?? ("bank-%d" % bank.id)
    *field in amount, time: card.field ?? bank.field
    account: card.number ?? bank.iban

# without an id of its own, the key is the trigger's: bank 1 recomputes
# payment 1, and card reads as None there
a total on card, bank:
    amount: card.amount ?? bank.amount

print(payment)
print(total)

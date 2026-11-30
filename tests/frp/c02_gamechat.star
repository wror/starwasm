# frp: 2.6 workaround
# gamechat (listing 2.4): two buttons with canned messages, merged into
# the text field: sOnegai.orElse(sThanks). starwasm's merge, `a ?? b`
# between lone variables, is orElse: the left one wins when both fire in
# one transaction (2.6.1). As in clearfield, the buttons' map to a
# message has to keep each click distinct (a struct block: its id), or
# a second click of the same button would map to the same string and
# not count as an event.
onegai:
    clicked: False
thanks:
    clicked: False
s_onegai:
    text: "Onegai shimasu" if onegai.clicked else ""
s_thanks:
    text: "Thank you" if thanks.clicked else ""
canned : s_onegai ?? s_thanks
print("text:", repr(canned.text))

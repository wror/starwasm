# frp: 3.2 workaround
# Form validation (listing 3.2): a name (non-blank, with a space), a
# spinner for the number of email addresses (1 to 4), that many email
# fields enabled (each must contain @; disabled ones don't fail), an
# error label beside each field, and OK enabled when all are valid.
# Sodium builds the email rows, their validation cells and the chain of
# lifts for allValid in a for loop.
#
# A loop can't make reactive variables, so the emails are one reactive
# list, and each validation is a list (one message per row): an input
# sets the whole list, as a form posted whole would. (Separate fields,
# e.g. a relation with a member per field, wouldn't do: a lone
# definition reads only a relation's current member, never all of
# them.) That's simpler than the book's code, but the rows are no longer
# separately reactive: editing one email recomputes every row.
MAX_EMAILS = 4
name : ""
number : 1
emails : [""] * MAX_EMAILS

def name_error(t):
    return "<-- enter something" if t.strip() == "" else "<-- must contain space" if " " not in t.strip() else ""

def email_error(i, e, n):
    return "" if i >= n else "<-- enter something" if e.strip() == "" else "<-- must contain @" if "@" not in e else ""

valid_name : name_error(name)
valid_number : "<-- must be 1 to %d" % MAX_EMAILS if number < 1 or number > MAX_EMAILS else ""
enabled : [i < number for i in range(MAX_EMAILS)]
valid_emails : [email_error(i, e, number) for i, e in enumerate(emails)]
all_valid : valid_name == "" and valid_number == "" and all([v == "" for v in valid_emails])

print("name", repr(valid_name), "| number", repr(valid_number), "| emails", valid_emails, "| enabled", enabled, "| OK", all_valid)

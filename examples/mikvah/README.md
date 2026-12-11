# Mikvah appointments

A port of [mikvhen](https://github.com/wror/mikvhen), a mikvah's booking
site, to bin/starserve (without its text messages):

    bin/starserve --journal=mikvah.journal examples/mikvah/mikvah.star

- calendar.star: dates, New York local time (with DST) and the NOAA
  sunset calculation the zmanim library does, in plain Starwasm.
- mikvah.star: the opening time of each day (from that day's zman, as
  mikvhen computes it, or what an admin sets in `day_config` at
  /admin/day_config), the times
  offered (`slots`), and the appointments: one per contact number, a new
  request replacing the old one, refused (`fail`) if someone else has
  that time or the mikvah has opened already that day. `alarm` wakes the
  program when the mikvah opens and at midnight, so what is offered
  follows the clock.
- index.html → pick_time.html → pick_pay.html are GET forms that carry
  the choices in the query (`$query.contact`, `?slots.day=Monday`); the
  last one posts the request, without an account (`anonymous_posts`).
- attendant.html is the attendants' list, for the users in `admins`
  (the first to sign up at /signup should be `admin`).

Test: tests/serve.sh (tests/serve/mikvah.out).

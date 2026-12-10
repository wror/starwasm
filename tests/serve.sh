#!/bin/sh
# Test of bin/starserve (EXTENSIONS.md, "Serving reactive programs"): serves
# examples/order/order.star, sends it the requests below with curl, and
# compares the responses (status line, Location, body) with
# tests/serve/order.out. Then restarts it on the same journal, and checks
# that the orders are back. Then the same for tests/serve/forms/forms.star,
# whose input is typed by its form (tests/serve/forms.out), and
# examples/payment/, a relation made by either of two forms' relations,
# which the page chooses between (tests/serve/payment.out).
cd "$(dirname "$0")/.."
if ! command -v curl > /dev/null; then
  echo "serve: skipped (no curl)"; exit 0
fi
mkdir -p out
port=${SERVE_PORT:-18473}
u=http://localhost:$port
journal=out/serve_order.journal
rm -f "$journal"
pid=
program=examples/order/order.star
start() {
  bin/starserve --addr=localhost:$port --now=2026-11-13T12:00:00Z --journal="$journal" $program > out/serve.log 2>&1 &
  pid=$!
  for _ in $(seq 100); do
    curl -s -o /dev/null $u/ && return 0
    kill -0 $pid 2> /dev/null || break
    sleep 0.2
  done
  echo "serve: the server did not start"; sed 's/^/    /' out/serve.log; exit 1
}
stop() {
  kill $pid 2> /dev/null; wait $pid 2> /dev/null
}
req() { # req <curl args...>: the request, then the response
  echo "== $*"
  curl -s -i "$@" | tr -d '\r' | grep -v '^Date:\|^Content-Length:\|^Content-Type:'
  echo
}
start
{
  req $u/
  req $u/new
  req $u/style.css -o /dev/null -w '%{http_code} %{content_type}\n'
  req -e $u/new -d 'symbol=ZVZZT&qty=1&price=1.0' $u/order_request
  req -e $u/new -d 'symbol=A<b>"&qty=5&price=2' $u/order_request
  req -e $u/new -d 'symbol=X&qty=abc&price=2' $u/order_request
  req -e $u/new -d 'symbol=X&qty=1&price=1e999' $u/order_request
  req "$u/edit?order=1"
  req -e "$u/edit?order=1" -d 'id=1&order.version=1&symbol=ZVZZT&qty=7&price=1.5' $u/order_request
  req -e "$u/edit?order=1" -d 'id=1&order.version=1&symbol=ZVZZT&qty=9&price=1.5' $u/order_request
  req -d 'id=2&qty=8' $u/order_request
  req -e $u/new -d 'symbol=+&qty=0&price=1' $u/order_request
  req -e $u/new -d 'qty=2&price=1' $u/order_request
  req -e $u/new -d 'symbol=BIG&qty=1000000&price=2' "$u/order_request?next=/"
  req -g -e $u/new -d 'symbol=N&qty=2&price=3' "$u/order_request?next=/edit?order={id}"
  req -e "$u/edit?order=3" -d 'id=3&cancel=yes' "$u/order_request?next=/"
  req -d 'value=1' $u/orderError
  req $u/index
  req "$u/edit?order=9"
  req $u/nosuch
  req -d 'qty=1' $u/order
  req -d 'qty=1' $u/nosuch
  req -X DELETE $u/order_request
  stop
  start
  echo "== after a restart"
  req $u/index.html
} > out/serve_order.got
stop
if cmp -s tests/serve/order.out out/serve_order.got; then
  echo "serve: ok ($(grep -c '^== ' out/serve_order.got) requests)"
else
  echo "serve: MISMATCH (expected vs got)"
  diff tests/serve/order.out out/serve_order.got | head -30 | sed 's/^/    /'
  exit 1
fi

# a form's types: an int, a float that may be left empty (None), a checkbox
program=tests/serve/forms/forms.star
journal=out/serve_forms.journal
rm -f "$journal"
start
{
  req -e $u/ -d 'name=a&qty=2&price=' $u/item
  req -e $u/ -d 'name=b&qty=3&price=2.5&gift=on' $u/item
  req -e $u/ -d 'name=c&qty=1.5&price=' $u/item
  req -e $u/ -d 'name=c&qty=4&price=x' $u/item
  req -e $u/ -d 'id=2&name=b&qty=3&price=' $u/item
  req $u/
} > out/serve_forms.got
stop
if cmp -s tests/serve/forms.out out/serve_forms.got; then
  echo "serve forms: ok ($(grep -c '^== ' out/serve_forms.got) requests)"
else
  echo "serve forms: MISMATCH (expected vs got)"
  diff tests/serve/forms.out out/serve_forms.got | head -30 | sed 's/^/    /'
  exit 1
fi

# one relation made by two forms' relations (a field template over both);
# the page shows the form `method` names
program=examples/payment/payment.star
journal=out/serve_payment.journal
rm -f "$journal"
start
{
  req $u/
  req -e $u/ -d 'amount=12.50&number=4242424242424242' $u/card
  req -e $u/ -d 'method=bank' $u/method
  req $u/
  req -e $u/ -d 'amount=99&iban=DE89370400440532013000&reference=rent' $u/bank
  req -e $u/ -d 'amount=abc&iban=X' $u/bank
  req -e $u/ -d 'amount=5&number=5555' $u/card
  req $u/
} > out/serve_payment.got
stop
if cmp -s tests/serve/payment.out out/serve_payment.got; then
  echo "serve payment: ok ($(grep -c '^== ' out/serve_payment.got) requests)"
else
  echo "serve payment: MISMATCH (expected vs got)"
  diff tests/serve/payment.out out/serve_payment.got | head -30 | sed 's/^/    /'
  exit 1
fi

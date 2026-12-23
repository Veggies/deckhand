# Shared by the mission scripts.
products=$(cat /mission/products.txt)

state() { docker inspect -f '{{.State.Status}}' "$1" 2>/dev/null || echo "no container"; }

# The answer of the API on port 8080: the body, then the status code on the last line.
request() { curl -s --noproxy '*' -m "${1:-4}" -w '\n%{http_code}' http://127.0.0.1:8080/products 2>/dev/null; }

has_products() { [ "$(head -n 3)" = "$products" ]; }

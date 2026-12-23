#!/usr/bin/env bash
# Changes the recipe but never runs the client.
cat >> /work/hello.rb <<'EOF'

file '/var/www/html/index.html' do
  content 'Hello, recipe'
end
EOF

#!/usr/bin/env bash
set -e
cat >> /work/hello.rb <<'EOF'

file '/var/www/html/index.html' do
  content 'Hello, recipe'
end
EOF
chef-client --local-mode /work/hello.rb

#!/usr/bin/env bash
# Replaces the health page resource instead of adding a second one.
cat > /work/hello.rb <<'EOF'
file '/var/www/html/index.html' do
  content 'Hello, recipe'
end
EOF
chef-client --local-mode /work/hello.rb

#!/usr/bin/env bash
# Rewrites the recipe so one loop describes both files.
set -e
cat > /work/hello.rb <<'EOF'
{ 'health.txt' => 'ok', 'index.html' => 'Hello, recipe' }.each do |name, text|
  file "/var/www/html/#{name}" do
    content text
  end
end
EOF
cd /work
chef-client -z hello.rb

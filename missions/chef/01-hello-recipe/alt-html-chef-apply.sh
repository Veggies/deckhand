#!/usr/bin/env bash
# Writes a full HTML page, uses more properties, and applies the recipe with chef-apply.
set -e
cat >> /work/hello.rb <<'EOF'

file "/var/www/html/index.html" do
  content <<~HTML
    <!doctype html>
    <h1>Hello, recipe</h1>
  HTML
  owner "root"
  mode "0644"
  action :create
end
EOF
cd /work
chef-apply hello.rb

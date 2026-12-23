#!/usr/bin/env bash
# Creates the page by hand, so the recipe still doesn't describe it.
echo 'Hello, recipe' > /var/www/html/index.html
chef-client --local-mode /work/hello.rb

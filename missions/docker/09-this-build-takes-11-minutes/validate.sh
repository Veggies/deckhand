#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
works=fail; fast=fail
image_works && works=pass
[ "$(build_after_change)" = cached ] && fast=pass
echo $works
echo $fast

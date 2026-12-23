#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
result() { if "$@"; then echo pass; else echo fail; fi; }
no_old_reports() { [ "$(old_reports)" = 0 ]; }
invoices_kept() { [ -n "$(invoices_status)" ]; }
result no_old_reports
result shop_answers
result invoices_kept
result report_done

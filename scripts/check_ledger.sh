#!/usr/bin/env bash
set -euo pipefail

REPORT="ledger_report.md"

if [[ ! -f "$REPORT" ]]; then
    echo "ERROR: Report file not found"
    exit 1
fi

grep -Fq -- "- Maintainer ID: 241008622" "$REPORT"
grep -Fq -- "- Total Transactions: 6" "$REPORT"
grep -Fq -- "- Approved Volume: \$3290" "$REPORT"
grep -Fq -- "- Flagged or Declined: 2" "$REPORT"
grep -Fq -- "- High-Value Transactions (>600): 5" "$REPORT"

echo "SUCCESS: Ledger report validation passed"

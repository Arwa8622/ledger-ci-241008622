#!/usr/bin/env bash
set -euo pipefail

REPORT="ledger_report.md"

if [[ ! -f "$REPORT" ]]; then
    echo "ERROR: Report file not found"
    exit 1
fi

grep -Fq -- "- Maintainer ID: 241008622" "$REPORT"
grep -Fq -- "- Total Transactions: 5" "$REPORT"
grep -Fq -- "- Approved Volume: \$2300" "$REPORT"
grep -Fq -- "- Flagged or Declined: 2" "$REPORT"
grep -Fq -- "- High-Value Transactions (>600): 4" "$REPORT"

echo "SUCCESS: Ledger report validation passed"

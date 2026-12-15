#!/usr/bin/env bash
set -euo pipefail

MAINTAINER_ID="241008622"
HIGH_VALUE_LIMIT=600
target_dir="${1:-batches}"

if [[ ! -d "$target_dir" ]]; then
    echo "ERROR: Directory '$target_dir' does not exist." >&2
    exit 1
fi

shopt -s nullglob
csv_files=("$target_dir"/*.csv)
shopt -u nullglob

if (( ${#csv_files[@]} == 0 )); then
    echo "ERROR: No CSV files found in '$target_dir'." >&2
    exit 1
fi

total_transactions=0
approved_volume=0
flagged_or_declined=0
high_value_transactions=0

declare -A category_count
declare -A category_approved
declare -A category_issues

for file in "${csv_files[@]}"; do
    while IFS=, read -r transaction_id category status amount || [[ -n "${transaction_id:-}" ]]; do
        amount="${amount//$'\r'/}"

        [[ "$transaction_id" == "transaction_id" ]] && continue
        [[ -z "$transaction_id" ]] && continue

        total_transactions=$((total_transactions + 1))

        category_count["$category"]=$(( ${category_count["$category"]:-0} + 1 ))

        if [[ "$status" == "APPROVED" ]]; then
            approved_volume=$((approved_volume + amount))
            category_approved["$category"]=$(( ${category_approved["$category"]:-0} + amount ))
        elif [[ "$status" == "FLAGGED" || "$status" == "DECLINED" ]]; then
            flagged_or_declined=$((flagged_or_declined + 1))
            category_issues["$category"]=$(( ${category_issues["$category"]:-0} + 1 ))
        fi

        if (( amount > HIGH_VALUE_LIMIT )); then
            high_value_transactions=$((high_value_transactions + 1))
        fi
    done < "$file"
done

echo "# Payment Ledger Audit Report"
echo "- Maintainer ID: $MAINTAINER_ID"
echo "- Total Transactions: $total_transactions"
echo "- Approved Volume: \$$approved_volume"
echo "- Flagged or Declined: $flagged_or_declined"
echo "- High-Value Transactions (>$HIGH_VALUE_LIMIT): $high_value_transactions"
echo
echo "## Breakdown by Category"

for category in "${!category_count[@]}"; do
    issues="${category_issues["$category"]:-0}"

    if (( issues > 0 )); then
        review="REVIEW"
    else
        review="CLEAR"
    fi

    echo "- $category: ${category_count["$category"]} transactions (\$${category_approved["$category"]:-0} approved, $issues issues) [$review]"
done | sort

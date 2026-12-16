#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="${1:-batches}"
MAINTAINER_ID="231018412"
HIGH_VALUE_LIMIT=600

if [[ ! -d "$TARGET_DIR" ]]; then
    echo "Error: Directory not found: $TARGET_DIR" >&2
    exit 1
fi

shopt -s nullglob
files=("$TARGET_DIR"/*.csv)

if [[ ${#files[@]} -eq 0 ]]; then
    echo "Error: No CSV files found" >&2
    exit 1
fi

total=0
approved_volume=0
flagged_declined=0
high_value=0

declare -A category_count
declare -A category_approved
declare -A category_issues

for file in "${files[@]}"; do
    while IFS=',' read -r tx_id category status amount; do
        [[ -z "$tx_id" ]] && continue

        ((total+=1))

        category_count["$category"]=$(( ${category_count["$category"]:-0} + 1 ))

        if [[ "$status" == "APPROVED" ]]; then
            approved_volume=$((approved_volume + amount))
            category_approved["$category"]=$(( ${category_approved["$category"]:-0} + amount ))
        else
            flagged_declined=$((flagged_declined + 1))
            category_issues["$category"]=$(( ${category_issues["$category"]:-0} + 1 ))
        fi

        if (( amount > HIGH_VALUE_LIMIT )); then
            ((high_value+=1))
        fi
    done < "$file"
done

echo "# Payment Ledger Audit Report"
echo "-Maintainer ID: $MAINTAINER_ID"
echo "-Total Transactions: $total"
echo "-Approved Volume: \$$approved_volume"
echo "-Flagged or Declined: $flagged_declined"
echo "-High-Value Transactions (>$HIGH_VALUE_LIMIT): $high_value"
echo
echo "## Breakdown by Category"

for category in $(printf '%s\n' "${!category_count[@]}" | sort); do
    count=${category_count["$category"]}
    approved=${category_approved["$category"]:-0}
    issues=${category_issues["$category"]:-0}

    if (( issues > 0 )); then
        label="REVIEW"
    else
        label="CLEAR"
    fi

    echo "-$category: $count transactions (\$$approved approved, $issues issues) [$label]"
done
CARD_NUMBER=TEST_SECRET

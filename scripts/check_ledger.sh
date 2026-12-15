#!/usr/bin/env bash
set -euo pipefail

failures=0

check_structure() {
    echo "Checking project structure..."

    local dir
    for dir in batches scripts tests/sample_batches; do
        if [[ ! -d "$dir" ]]; then
            echo "[FAIL] Missing directory: $dir" >&2
            ((failures += 1))
        fi
    done

    if [[ ! -f "tests/expected_output.txt" ]]; then
        echo "[FAIL] Missing tests/expected_output.txt" >&2
        ((failures += 1))
    fi
}

check_scripts() {
    echo "Checking scripts..."

    local script first_line
    shopt -s nullglob
    local scripts=(scripts/*.sh)
    shopt -u nullglob

    if (( ${#scripts[@]} == 0 )); then
        echo "[FAIL] No shell scripts found." >&2
        ((failures += 1))
        return
    fi

    for script in "${scripts[@]}"; do
        first_line=$(head -n 1 "$script")
        first_line="${first_line//$'\r'/}"

        if [[ "$first_line" != "#!/usr/bin/env bash" && "$first_line" != "#!/bin/bash" ]]; then
            echo "[FAIL] Invalid shebang: $script" >&2
            ((failures += 1))
        fi

        if [[ ! -x "$script" ]]; then
            echo "[FAIL] Script is not executable: $script" >&2
            ((failures += 1))
        fi

        if ! bash -n "$script"; then
            echo "[FAIL] Syntax error: $script" >&2
            ((failures += 1))
        fi
    done
}

check_secrets() {
    echo "Checking for secrets..."

    if grep -rnE --exclude="check_ledger.sh" \
        '(CARD_NUMBER=|CVV=|SECRET_KEY=)' batches/ scripts/; then
        echo "[FAIL] Potential secrets detected." >&2
        ((failures += 1))
    fi
}

check_batches() {
    echo "Checking CSV files..."

    local filepath line_num tx_id category status amount extra

    shopt -s nullglob
    local csv_files=(batches/*.csv)
    shopt -u nullglob

    if (( ${#csv_files[@]} == 0 )); then
        echo "[FAIL] No CSV files found in batches/." >&2
        ((failures += 1))
        return
    fi

    for filepath in "${csv_files[@]}"; do
        if [[ ! -s "$filepath" ]]; then
            echo "[FAIL] Empty CSV file: $filepath" >&2
            ((failures += 1))
            continue
        fi

        line_num=0

        while IFS=, read -r tx_id category status amount extra || [[ -n "${tx_id:-}" ]]; do
            ((line_num += 1))

            amount="${amount//$'\r'/}"
            extra="${extra//$'\r'/}"

            # Skip the CSV header.
            [[ "$tx_id" == "transaction_id" ]] && continue

            if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
                echo "[FAIL] $filepath line $line_num: Invalid number of columns or empty required field." >&2
                ((failures += 1))
            fi

            if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
                echo "[FAIL] $filepath line $line_num: Invalid status '$status'." >&2
                ((failures += 1))
            fi

            if [[ ! "$amount" =~ ^[0-9]+$ ]]; then
                echo "[FAIL] $filepath line $line_num: Invalid amount '$amount'." >&2
                ((failures += 1))
            fi
        done < "$filepath"
    done
}

check_functional_test() {
    echo "Running functional test..."

    if ! diff -u \
        <(./scripts/generate_ledger.sh tests/sample_batches) \
        tests/expected_output.txt; then
        echo "[FAIL] Generated report does not match expected output." >&2
        ((failures += 1))
    fi
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test

if (( failures == 0 )); then
    echo "RESULT: ALL CHECKS PASSED!"
    exit 0
else
    echo "RESULT: $failures CHECK(S) FAILED!" >&2
    exit 1
fi

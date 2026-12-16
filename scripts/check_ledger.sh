#!/usr/bin/env bash
set -uo pipefail

FAILURES=0

pass() {
    echo "[PASS] $1"
}

fail() {
    echo "[FAIL] $1"
    ((FAILURES+=1))
}

check_structure() {
    for path in batches scripts tests/sample_batches tests/expected_output.txt; do
        if [[ ! -e "$path" ]]; then
            fail "Missing: $path"
            return
        fi
    done
    pass "Project structure"
}

check_scripts() {
    local ok=1
    for script in scripts/generate_ledger.sh scripts/check_ledger.sh; do
        if [[ ! -x "$script" ]] || ! bash -n "$script"; then
            echo "[FAIL] Script check: $script"
            ok=0
        fi
    done
    if (( ok )); then
        pass "Scripts and Bash syntax"
    else
        fail "Scripts check"
    fi
}
check_secrets() {
    if grep -nE 'CARD_NUMBER=|CVV=|SECRET_KEY=' scripts/generate_ledger.sh batches/*.csv tests/sample_batches/*.csv 2>/dev/null; then
        fail "Secret scan"
    else
        pass "Secret scan"
    fi
}
check_csv() {
    local ok=1
    for file in batches/*.csv tests/sample_batches/*.csv; do
        while IFS=',' read -r id category status amount extra; do
            if [[ -z "$id" || -z "$category" || -z "$status" || -z "$amount" || -n "$extra" ]]; then
                echo "[FAIL] Invalid CSV row: $file"
                ok=0
            elif [[ ! "$status" =~ ^(APPROVED|FLAGGED|DECLINED)$ ]]; then
                echo "[FAIL] Invalid status: $file"
                ok=0
            elif [[ ! "$amount" =~ ^[1-9][0-9]*$ ]]; then
                echo "[FAIL] Invalid amount: $file"
                ok=0
            fi
        done < "$file"
    done

    if (( ok )); then
        pass "CSV validation"
    else
        fail "CSV validation"
    fi
}

check_functional() {
    if diff -u tests/expected_output.txt <(./scripts/generate_ledger.sh tests/sample_batches); then
        pass "Functional output"
    else
        fail "Functional output"
    fi
}

echo "=== Payment Ledger CI Checks ==="
check_structure
check_scripts
check_secrets
check_csv
check_functional

if (( FAILURES > 0 )); then
    echo "CI FAILED: $FAILURES check(s) failed."
    exit 1
fi

echo "CI PASSED: All checks passed."

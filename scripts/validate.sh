#!/usr/bin/env bash
set -euo pipefail

PASSED=0
WARNINGS=0
FAILED=0

pass() {
  echo "✓ $1"
  PASSED=$((PASSED + 1))
}

warn() {
  echo "⚠ $1"
  WARNINGS=$((WARNINGS + 1))
}

fail() {
  echo "✗ $1"
  FAILED=$((FAILED + 1))
}

check_file() {
  [[ -f "$1" ]] && pass "$1" || fail "$1 missing"
}

check_dir() {
  [[ -d "$1" ]] && pass "$1/" || fail "$1/ missing"
}

check_cmd() {
  command -v "$1" >/dev/null 2>&1 && pass "$1 installed" || warn "$1 missing"
}

echo "===================================================="
echo "Infrastructure Project Validation"
echo "===================================================="
echo ""

echo "Project"
echo "-------"
check_file "README.md"
check_file "Makefile"
check_file "docker-compose.yml"
check_file ".env.example"
check_file ".gitignore"
check_dir "docs"
check_dir "scripts"
echo ""

echo "Scripts"
echo "-------"
check_file "scripts/install.sh"
check_file "scripts/bootstrap.sh"
check_file "scripts/validate.sh"
check_file "scripts/generate-secrets.sh"
echo ""

echo "GitHub Actions"
echo "--------------"
check_file ".github/workflows/validate.yml"
echo ""

echo "Tools"
echo "-----"
check_cmd "docker"
check_cmd "make"
check_cmd "git"
check_cmd "curl"
check_cmd "openssl"
echo ""

echo "Docker Compose"
echo "--------------"
if docker compose config >/dev/null 2>&1; then
  pass "docker compose config"
else
  fail "docker compose config failed"
fi
echo ""

echo "Result"
echo "------"
echo "Passed:   $PASSED"
echo "Warnings: $WARNINGS"
echo "Failed:   $FAILED"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi

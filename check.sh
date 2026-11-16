#!/bin/zsh
# The same checks CI runs: format/lint (warnings are errors), build, tests.
set -euo pipefail
cd "$(dirname "$0")"
swift format lint --strict --recursive Sources Tests Package.swift
./build.sh --test

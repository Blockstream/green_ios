#!/usr/bin/env bash
# Writes lightning/Generated/BuildConfig.swift from GREENLIGHT_CERT and GREENLIGHT_KEY.
# Environment variables win; otherwise the same keys are read from local.properties.
set -euo pipefail

ROOT="${SRCROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
OUTPUT="$ROOT/lightning/Generated/BuildConfig.swift"
LOCAL_PROPERTIES="$ROOT/local.properties"

local_property() {
  local name=$1 line
  [ -f "$LOCAL_PROPERTIES" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in
      "$name"=*)
        printf '%s' "${line#"$name"=}"
        return 0
        ;;
    esac
  done < "$LOCAL_PROPERTIES"
}

resolve() {
  local name=$1
  case $name in
    GREENLIGHT_CERT)
      if [ -n "${GREENLIGHT_CERT+x}" ]; then
        printf '%s' "$GREENLIGHT_CERT"
        return 0
      fi
      ;;
    GREENLIGHT_KEY)
      if [ -n "${GREENLIGHT_KEY+x}" ]; then
        printf '%s' "$GREENLIGHT_KEY"
        return 0
      fi
      ;;
  esac
  local_property "$name"
}

cert=$(resolve GREENLIGHT_CERT)
key=$(resolve GREENLIGHT_KEY)

if [ "${CI:-}" = true ]; then
  missing=()
  [ -z "$cert" ] && missing+=(GREENLIGHT_CERT)
  [ -z "$key" ] && missing+=(GREENLIGHT_KEY)
  if [ ${#missing[@]} -eq 1 ]; then
    printf '%s must be set on CI\n' "${missing[0]}" >&2
    exit 1
  elif [ ${#missing[@]} -gt 1 ]; then
    printf '%s and %s must be set on CI\n' "${missing[0]}" "${missing[1]}" >&2
    exit 1
  fi
fi

mkdir -p "$(dirname "$OUTPUT")"
{
  printf 'enum BuildConfig {\n'
  printf '    static let GREENLIGHT_CERT = "%s"\n' "$cert"
  printf '    static let GREENLIGHT_KEY = "%s"\n' "$key"
  printf '}\n'
} > "$OUTPUT"

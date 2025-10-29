#!/usr/bin/env bash

set -euo pipefail

BASE_URL="http://localhost:8080/api/books"

if [ -t 1 ]; then
  C_RESET="\033[0m"
  C_CYAN="\033[36m"
  C_MAGENTA="\033[35m"
  C_GREEN="\033[32m"
  C_YELLOW="\033[33m"
  C_RED="\033[31m"
else
  C_RESET=""; C_CYAN=""; C_MAGENTA=""; C_GREEN=""; C_YELLOW=""; C_RED="";
fi

have_jq() { command -v jq >/dev/null 2>&1; }

pretty_print_json() {
  local f="$1"
  if [ ! -s "$f" ]; then return 0; fi
  if have_jq && jq . "$f" >/dev/null 2>&1; then
    jq . "$f"
  else
    cat "$f"
  fi
}

status_color() {
  case "$1" in
    2*) echo -n "$C_GREEN" ;;
    3*) echo -n "$C_CYAN" ;;
    4*) echo -n "$C_YELLOW" ;;
    5*) echo -n "$C_RED" ;;
    *)  echo -n "$C_MAGENTA" ;;
  esac
}

print_req() {
  local label="$1"; shift
  local method="$1"; shift
  local url="$1"; shift
  local data="${1:-}"

  local body_file
  body_file="$(mktemp)"

  if [ -n "$data" ]; then
    status=$(curl -sS -o "$body_file" -w '%{http_code}' -X "$method" "$url" \
      -H 'Content-Type: application/json' \
      -d "$data")
  else
    status=$(curl -sS -o "$body_file" -w '%{http_code}' -X "$method" "$url")
  fi

  local sc
  sc=$(status_color "$status")

  echo -e "${C_MAGENTA}--- $label ---${C_RESET}"
  echo -e "${C_CYAN}Method:${C_RESET} $method"
  echo -e "${C_CYAN}URL:${C_RESET} $url"
  echo -e "${C_CYAN}Status:${C_RESET} ${sc}$status${C_RESET}"
  if [ -n "$data" ]; then
    echo -e "${C_CYAN}Request Body:${C_RESET}"
    if have_jq && echo "$data" | jq . >/dev/null 2>&1; then
      echo "$data" | jq .
    else
      echo "$data"
    fi
  fi
  if [ -s "$body_file" ]; then
    echo -e "${C_CYAN}Response Body:${C_RESET}"
    pretty_print_json "$body_file"
  fi
  echo

  LAST_BODY_FILE="$body_file"
}

create_payload='{
  "title": "Dune",
  "author": "Frank Herbert",
  "year": 1965,
  "description": "Sci-fi classic"
}'
print_req "CREATE (POST /api/books)" POST "$BASE_URL" "$create_payload"

BOOK_ID=$(grep -o '"id"[[:space:]]*:[[:space:]]*[0-9]\+' "$LAST_BODY_FILE" | head -n1 | sed 's/[^0-9]//g' || true)
if [ -z "${BOOK_ID:-}" ]; then
  tmp_headers="$(mktemp)"
  tmp_body="$(mktemp)"
  curl -sS -D "$tmp_headers" -o "$tmp_body" -X POST "$BASE_URL" \
    -H 'Content-Type: application/json' \
    -d "$create_payload" >/dev/null 2>&1 || true
  BOOK_ID=$(grep -i '^Location:' "$tmp_headers" | awk -F/ '{print $NF}' | tr -d '\r' | tr -d '\n')
fi
if [ -z "${BOOK_ID:-}" ]; then
  echo "Note: could not capture BOOK_ID from response. Following ID-based requests will be skipped."
fi

print_req "LIST (GET /api/books)" GET "$BASE_URL"

if [ -n "${BOOK_ID:-}" ]; then
  print_req "GET BY ID (GET /api/books/{id})" GET "$BASE_URL/${BOOK_ID}"
fi

update_payload='{
  "title": "Dune (Updated)",
  "author": "Frank Herbert",
  "year": 1966,
  "description": "Updated description"
}'
if [ -n "${BOOK_ID:-}" ]; then
  print_req "UPDATE (PUT /api/books/{id})" PUT "$BASE_URL/${BOOK_ID}" "$update_payload"
fi

if [ -n "${BOOK_ID:-}" ]; then
  print_req "DELETE (DELETE /api/books/{id})" DELETE "$BASE_URL/${BOOK_ID}"
fi

if [ -n "${BOOK_ID:-}" ]; then
  print_req "VERIFY NOT FOUND (GET /api/books/{id})" GET "$BASE_URL/${BOOK_ID}"
fi

echo "--- DONE ---"


#!/bin/bash

# check if required programs are installed
check_prerequisites() {
  local required_commands=("grep" "cut" "echo" "jq" "realpath")

  # Accept more requirements passed as arguments
  if [ $# -gt 0 ]; then
    required_commands+=("$@")
  fi

  # Check if required commands are installed
  for cmd in "${required_commands[@]}"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
      echo "[ERROR] $cmd is not installed." >&2
      exit 1
    fi
  done
}

# Check if a value is in an array
# Usage: in_array value array
# - value: the value to check
# - array: the array to check against (passed as a string)
in_array() {
  local value="$1"
  shift

  # If one argument left and it contains newlines, treat it as multiline string
  if [[ $# -eq 1 && "$1" == *$'\n'* ]]; then
    local line
    while IFS= read -r line; do
      if [[ "$line" == "$value" ]]; then
        return 0
      fi
    done <<<"$1"
  else
    local element
    for element in "$@"; do
      if [[ "$element" == "$value" ]]; then
        return 0
      fi
    done
  fi

  return 1
}

colorize_output() {
  local input="$1"
  local color="${2:-green}" # Default color is green
  local color_code

  # Map color names to ANSI codes
  case "$color" in
  black) color_code="0;30" ;;
  red) color_code="0;31" ;;
  green) color_code="0;32" ;;
  yellow) color_code="0;33" ;;
  blue) color_code="0;34" ;;
  magenta) color_code="0;35" ;;
  cyan) color_code="0;36" ;;
  white) color_code="0;37" ;;
  *) color_code="0;32" ;; # Default to green
  esac

  # Print each line with color
  while IFS= read -r line; do
    echo -e "\e[${color_code}m${line}\e[0m"
  done <<<"$input"
}

# Prompt the user for a value with a default
# Usage: prompt_default_value "Enter your name" "John Doe"
prompt_default_value() {
  local prompt="$1"
  local default="$2"

  local input=''
  read -p "$prompt [$default]: " input
  read_status="$?"
  echo "${input:-$default}" # If input is empty, return default value
  return $read_status       # Return the status of the read command
}

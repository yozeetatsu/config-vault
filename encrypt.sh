#!/bin/bash
set -euo pipefail

ENCRYPTION_KEY="${ENCRYPTION_KEY:-}"

encrypt_file() {
    local input_file="$1"
    local output_file="${2:-$input_file.enc}"

    if [ ! -f "$input_file" ]; then
        echo "Input file not found: $input_file"
        exit 1
    fi

    if [ -z "$ENCRYPTION_KEY" ]; then
        echo "ENCRYPTION_KEY environment variable not set"
        exit 1
    fi

    openssl enc -aes-256-cbc -salt -pbkdf2 -pass pass:"$ENCRYPTION_KEY" -in "$input_file" -out "$output_file"
    echo "Encrypted: $input_file -> $output_file"
}

encrypt_string() {
    local input_string="$1"

    if [ -z "$ENCRYPTION_KEY" ]; then
        echo "ENCRYPTION_KEY environment variable not set"
        exit 1
    fi

    echo -n "$input_string" | openssl enc -aes-256-cbc -salt -pbkdf2 -pass pass:"$ENCRYPTION_KEY" -base64
}

encrypt_directory() {
    local input_dir="$1"
    local output_dir="${2:-$input_dir.encrypted}"

    if [ ! -d "$input_dir" ]; then
        echo "Input directory not found: $input_dir"
        exit 1
    fi

    mkdir -p "$output_dir"

    find "$input_dir" -type f | while read -r file; do
        relative_path="${file#$input_dir/}"
        output_file="$output_dir/$relative_path.enc"
        mkdir -p "$(dirname "$output_file")"
        encrypt_file "$file" "$output_file"
    done

    echo "Encrypted directory: $input_dir -> $output_dir"
}

case "${1:-}" in
    file)
        if [ $# -lt 2 ]; then
            echo "Usage: $0 file <input_file> [output_file]"
            exit 1
        fi
        encrypt_file "$2" "${3:-}"
        ;;
    string)
        if [ $# -lt 2 ]; then
            echo "Usage: $0 string <input_string>"
            exit 1
        fi
        encrypt_string "$2"
        ;;
    dir)
        if [ $# -lt 2 ]; then
            echo "Usage: $0 dir <input_dir> [output_dir]"
            exit 1
        fi
        encrypt_directory "$2" "${3:-}"
        ;;
    *)
        echo "Usage: $0 {file|string|dir}"
        exit 1
        ;;
esac

#!/bin/bash
set -euo pipefail

VAULT_DIR="${VAULT_DIR:-$HOME/.config-vault}"
VAULT_KEY="${VAULT_KEY:-$HOME/.vault-key}"

init_vault() {
    if [ -d "$VAULT_DIR" ]; then
        echo "Vault already exists at $VAULT_DIR"
        exit 1
    fi

    mkdir -p "$VAULT_DIR"

    if [ ! -f "$VAULT_KEY" ]; then
        openssl rand -base64 32 > "$VAULT_KEY"
        chmod 600 "$VAULT_KEY"
        echo "Generated vault key at $VAULT_KEY"
    fi

    echo "Vault initialized at $VAULT_DIR"
}

store_secret() {
    local name="$1"
    local value="$2"

    if [ ! -d "$VAULT_DIR" ]; then
        echo "Vault not initialized. Run: $0 init"
        exit 1
    fi

    local encrypted_file="$VAULT_DIR/$name.enc"
    echo -n "$value" | openssl enc -aes-256-cbc -salt -pbkdf2 -pass file:"$VAULT_KEY" -out "$encrypted_file"
    chmod 600 "$encrypted_file"
    echo "Stored secret: $name"
}

get_secret() {
    local name="$1"
    local encrypted_file="$VAULT_DIR/$name.enc"

    if [ ! -f "$encrypted_file" ]; then
        echo "Secret not found: $name" >&2
        exit 1
    fi

    openssl enc -aes-256-cbc -d -pbkdf2 -pass file:"$VAULT_KEY" -in "$encrypted_file"
}

list_secrets() {
    if [ ! -d "$VAULT_DIR" ]; then
        echo "Vault not initialized"
        exit 1
    fi

    echo "Secrets in vault:"
    for file in "$VAULT_DIR"/*.enc; do
        if [ -f "$file" ]; then
            basename "$file" .enc
        fi
    done
}

delete_secret() {
    local name="$1"
    local encrypted_file="$VAULT_DIR/$name.enc"

    if [ ! -f "$encrypted_file" ]; then
        echo "Secret not found: $name"
        exit 1
    fi

    rm "$encrypted_file"
    echo "Deleted secret: $name"
}

case "${1:-}" in
    init)
        init_vault
        ;;
    store)
        if [ $# -lt 3 ]; then
            echo "Usage: $0 store <name> <value>"
            exit 1
        fi
        store_secret "$2" "$3"
        ;;
    get)
        if [ $# -lt 2 ]; then
            echo "Usage: $0 get <name>"
            exit 1
        fi
        get_secret "$2"
        ;;
    list)
        list_secrets
        ;;
    delete)
        if [ $# -lt 2 ]; then
            echo "Usage: $0 delete <name>"
            exit 1
        fi
        delete_secret "$2"
        ;;
    *)
        echo "Usage: $0 {init|store|get|list|delete}"
        exit 1
        ;;
esac

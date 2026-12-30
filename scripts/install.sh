#!/usr/bin/env bash
FLAKE=$1
HOST=$2
EXTRAFLAGS=()

shift 2

while [[ "$#" -gt 0 ]]; do
    case $1 in
    --identity)
        IDENTITY=$2
        shift
        ;;
    -v)
        EXTRAFLAGS+=("--debug")
        ;;
    *)
        EXTRAFLAGS+=("$1")
        ;;
    esac
    shift
done

if [[ -z "$FLAKE" || -z "$HOST" ]]; then
    echo "FLAKE and HOST not given!"
    echo ""
    echo "Usage:"
    echo "  $(basename "$0") .#flakeattr user@hostname [--identity /path/to/identity.sops] [-v]"
    exit 1
fi

if [[ -z "$IDENTITY" ]]; then
    default_identity="hosts/${FLAKE##*#}/identity.sops"

    if [[ -f "$default_identity" ]]; then
        IDENTITY="$default_identity"
    fi
fi

echo "FLAKE      = $FLAKE"
echo "HOST       = $HOST"
echo "IDENTITY   = $IDENTITY"
echo "EXTRAFLAGS = ${EXTRAFLAGS[*]}"

read -p "Install? [y/N]: " -r
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "> starting installation"
    FLAGS=("--flake" "$FLAKE" "--option" "accept-flake-config" "true")

    umask 077
    temp=$(mktemp -d)
    trap 'rm -rf "$temp"' EXIT

    if [[ -n "$IDENTITY" ]]; then
        echo "> decrypting age identity from $IDENTITY"
        install -d -m700 "$temp/var/lib/sops-nix"
        sops --decrypt "$IDENTITY" >"$temp/var/lib/sops-nix/key.txt"
        chmod 400 "$temp/var/lib/sops-nix/key.txt"
        FLAGS+=("--extra-files" "$temp")
    fi

    echo "> running nixos-anywhere"
    set -x
    nixos-anywhere "$HOST" "${FLAGS[@]}" "${EXTRAFLAGS[@]}"
fi

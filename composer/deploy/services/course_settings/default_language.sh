#!/bin/sh
# Hand the lab one value from the platform secrets: the notebooks' default language.
#
# The DLI secrets service writes /dli/secrets/.env from this repository's secrets.env, whose
# COURSE_DEFAULT_LANGUAGE line names the publishing project's own CI variable. The lab runs
# Jupyter as root, so the lab container must never mount the secrets file: this service reads
# the one line and writes only its value to a volume the lab mounts read-only.
#
# Order: the secrets file, then COURSE_DEFAULT_LANGUAGE from task1/.env, then en.
set -eu
secrets=${COURSE_SECRETS_FILE:-/run/dli-secrets/.env}
settings=${COURSE_SETTINGS_DIR:-/course-settings}

value=
if [ -f "$secrets" ] && [ -r "$secrets" ]; then
    value=$(sed -n 's/^[[:space:]]*COURSE_DEFAULT_LANGUAGE[[:space:]]*=[[:space:]]*//p' "$secrets" \
        | tail -n 1 | tr -d "\r\"' ")
fi
if [ -z "$value" ]; then
    value=${COURSE_DEFAULT_LANGUAGE:-}
fi
case "$value" in
    *[!A-Za-z_-]*)
        echo "Ignoring a COURSE_DEFAULT_LANGUAGE value with unexpected characters" >&2
        value=
        ;;
esac
if [ -z "$value" ]; then
    value=en
fi

printf '%s\n' "$value" > "$settings/default-language.tmp"
mv "$settings/default-language.tmp" "$settings/default-language"
echo "Course default language: $value"
if [ "${COURSE_SETTINGS_ONCE:-}" = 1 ]; then
    exit 0
fi
exec sleep infinity

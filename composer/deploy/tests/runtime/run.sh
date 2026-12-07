#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
name="cfx15-runtime-${CI_JOB_ID:-local-$$}"
cleanup() {
    docker rm -f "$name-compose" "$name-check" "$name-facade" "$name-wrapper" "$name-provider" "$name-settings" >/dev/null 2>&1 || true
    docker image rm "$name-check" "$name-facade" "$name-wrapper" "$name-settings-image" >/dev/null 2>&1 || true
}
trap cleanup EXIT HUP INT TERM
# Parse both launch configurations with the platform's actual legacy Compose.
# Copy only public YAML; no repository or host credential file enters the fixture.
docker run -d --name "$name-compose" -e DEV_NGINX_PORT=80 -e DEV_ASSESSMENT_PORT=8080 \
    --entrypoint /bin/sh docker/compose:1.23.2 -c 'mkdir -p /task /dli/secrets; touch /task/.env-dev; echo DLI_SECRETS_SENTINEL=fixture > /dli/secrets/.env; sleep 3600' >/dev/null
for file in docker-compose.yml docker-compose.override.yml docker-compose.deployment.yml; do
    docker cp "$file" "$name-compose:/task/$file"
done
# Real build-context files are checked by test_rag_runtime; this fixture parses YAML only.
find . -type d -print | docker exec -i -w /task "$name-compose" sh -c 'while IFS= read -r directory; do mkdir -p "$directory"; done'
docker exec -w /task "$name-compose" docker-compose -f docker-compose.yml -f docker-compose.override.yml config --services
docker exec -w /task "$name-compose" docker-compose -f docker-compose.yml -f docker-compose.deployment.yml config --services
# The lab runs Jupyter as root, so it must never see the platform secrets: only course_settings
# mounts /dli/secrets/.env, read-only, and the lab reads one value from course_settings' volume.
docker exec -w /task "$name-compose" docker-compose -f docker-compose.yml -f docker-compose.deployment.yml config \
    > "$name-deployment.yml"
service_block() {
    awk -v service="  $1:" '$0 == service {inside = 1; next} inside && /^  [A-Za-z_]+:$/ {inside = 0} inside' "$name-deployment.yml"
}
if service_block lab | grep -q -e '/dli/secrets' -e 'DLI_SECRETS_SENTINEL'; then
    echo 'The lab container must not mount or load /dli/secrets/.env' >&2
    exit 1
fi
service_block lab | grep -q 'course_settings:/dli/course-settings:ro' \
    || { echo 'The lab must mount the course_settings volume read-only' >&2; exit 1; }
service_block course_settings | grep -q -- '- /dli/secrets/.env:/run/dli-secrets/.env:ro' \
    || { echo 'course_settings must mount /dli/secrets/.env read-only' >&2; exit 1; }
service_block litellm_wrapper | grep -q 'DLI_SECRETS_SENTINEL' \
    || { echo 'Fixture check: the secrets sentinel did not reach litellm_wrapper' >&2; exit 1; }
# course_settings runs the image the course builds; build it from the same Dockerfile.
service_block course_settings | grep -qx '    image: <placeholder>' \
    || { echo 'course_settings must run the course-built image in deployment' >&2; exit 1; }
settings_image="$name-settings-image"
docker build -q -t "$settings_image" services/python_runtime >/dev/null
rm -f "$name-deployment.yml"
# The default-language reader: the secrets file wins, then the compose default, then en, and a
# value that is not a plain language code is ignored. Only the language reaches its output.
check_language() {
    expected=$1 env_value=$2 secrets=$3
    docker rm -f "$name-settings" >/dev/null 2>&1 || true
    docker create --name "$name-settings" --entrypoint sh -e COURSE_SETTINGS_ONCE=1 \
        -e COURSE_SETTINGS_DIR=/tmp -e COURSE_SECRETS_FILE=/tmp/secrets.env \
        -e COURSE_DEFAULT_LANGUAGE="$env_value" "$settings_image" /tmp/default_language.sh >/dev/null
    docker cp services/course_settings/default_language.sh "$name-settings:/tmp/default_language.sh"
    if [ -n "$secrets" ]; then
        printf '%b' "$secrets" > "$name-secrets.env"
        docker cp "$name-secrets.env" "$name-settings:/tmp/secrets.env"
        rm -f "$name-secrets.env"
    fi
    docker start -a "$name-settings" >/dev/null
    actual=$(docker cp "$name-settings:/tmp/default-language" - | tar -xO)
    [ "$actual" = "$expected" ] || { echo "course_settings wrote '$actual', expected '$expected'" >&2; exit 1; }
}
fixture='NVIDIA_API_KEY=nvapi-fixture-not-a-key\nNEBIUS_BASE_URL=https://fixture.invalid/v1\n'
check_language tw en "${fixture}COURSE_DEFAULT_LANGUAGE=tw\n"
check_language ja en "${fixture}COURSE_DEFAULT_LANGUAGE=\"ja\"\r\n"
check_language zh zh "$fixture"
check_language en '' ''
check_language en '' "${fixture}COURSE_DEFAULT_LANGUAGE=tw;id\n"
echo 'course_settings: secrets file, compose default, en fallback, and rejection all hold'
# Build the exact production recipes; credentials never enter either build.
docker build -t "$name-facade" -f services/model/llm_client.Dockerfile services/model
docker build -t "$name-wrapper" -f services/model/litellm_wrapper.Dockerfile services/model
docker run -d --name "$name-provider" --entrypoint python "$name-facade" -c 'import time; time.sleep(3600)' >/dev/null
docker cp tests/runtime/provider_fixture.py "$name-provider:/app/provider_fixture.py"
docker exec -d "$name-provider" python /app/provider_fixture.py
docker run -d --name "$name-wrapper" --network "container:$name-provider" \
    -e TEST_PRIMARY=synthetic-primary -e TEST_FALLBACK=synthetic-fallback \
    -e TEST_FALLBACK_BASE=http://127.0.0.1:9102/v1 \
    -e 'DLI_LLM_PROVIDERS=[{"base_url":"http://127.0.0.1:9101/v1","api_key_env":"TEST_PRIMARY"}]' \
    -e 'DLI_LLM_FALLBACK_PROVIDER={"base_url_env":"TEST_FALLBACK_BASE","api_key_env":"TEST_FALLBACK"}' \
    -e LLM_RETRY_ATTEMPTS=2 -e LLM_CACHE_PACING=off "$name-wrapper" >/dev/null
docker run -d --name "$name-facade" --network "container:$name-provider" \
    -e LLM_WRAPPER_URL=http://127.0.0.1:9001 -e LLM_USE_WRAPPER_DEFAULT=true \
    -e LLM_LOCAL_RETRIEVAL=true \
    -e 'LLM_REQUIRED_MODELS=["nvidia/nemotron-3.5-lightning-30b-a3b"]' "$name-facade" >/dev/null
docker build -t "$name-check" --build-arg FACADE_IMAGE="$name-facade" --build-arg WRAPPER_IMAGE="$name-wrapper" tests/runtime
docker run --name "$name-check" --network "container:$name-provider" "$name-check"

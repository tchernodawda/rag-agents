# Jaeger's newest release with its Alpine packages brought up to date (musl and zlib carry fixes newer than the
# release). Raise the tag when Jaeger publishes a newer release.
FROM jaegertracing/jaeger:2.23.0
USER root
RUN apk upgrade --no-cache
# The user the release image runs as.
USER 10001

ARG FACADE_IMAGE
ARG WRAPPER_IMAGE
FROM ${WRAPPER_IMAGE} AS recordings
FROM ${FACADE_IMAGE}
# The service image ships without pip; this test image takes the interpreter's bundled pip to add the client SDK.
RUN python -m ensurepip && \
    python -m pip install --no-cache-dir --root-user-action ignore langchain-nvidia-ai-endpoints==1.5.0 && \
    python -m pip check
COPY --from=recordings /app/course_cache /recordings
COPY smoke.py /app/smoke.py
ENTRYPOINT ["python", "/app/smoke.py"]

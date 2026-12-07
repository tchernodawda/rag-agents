# Use a base image with Python
FROM python:3.12-slim

# Set working directory
WORKDIR /dli

# The base image's security updates, then the lab's tools.
RUN apt-get update && apt-get upgrade -y && apt-get install -y apt-utils
RUN apt-get update && apt-get install -y \
    build-essential bash curl unzip wget git libgl1 tree nodejs npm && \
    rm -rf /var/lib/apt/lists/*

# Python packages: requirements.txt lists what the courses use; requirements.lock is the complete, audited set,
# installed exactly as written (torch from PyTorch's CPU index). update-requirements.sh refreshes both.
# pip check may report one missing requirement, Ragas's diskcache, which the lock leaves out on purpose.
COPY composer/requirements.txt composer/requirements.lock ./
RUN pip install --no-cache-dir --root-user-action ignore --upgrade pip setuptools wheel && \
    pip install --no-cache-dir --root-user-action ignore --no-deps \
        --extra-index-url https://download.pytorch.org/whl/cpu -r requirements.lock && \
    { pip check || true; } > pip-check.txt && \
    if grep -v -E '^(No broken requirements found\.|ragas [^ ]+ requires diskcache, which is not installed\.)$' pip-check.txt; \
    then echo "pip check found more than the diskcache omission" >&2; exit 1; fi && \
    rm pip-check.txt

COPY composer/jupyter/ /opt/jupyter_cfg/
RUN rm -rf /root/.jupyter/* \
    && cp /opt/jupyter_cfg/bashrc /root/.bashrc \
    && mkdir -p /root/.jupyter \
    && cp -r /opt/jupyter_cfg/.jupyter/* /root/.jupyter/ \
    && mkdir -p /usr/local/share/jupyter/lab/settings \
    && cp -r /opt/jupyter_cfg/.jupyter /root/.jupyter \
    && cp /opt/jupyter_cfg/overrides.json /usr/local/share/jupyter/lab/settings/overrides.json

WORKDIR /dli/task

# Expose port 8888 for JupyterLab
EXPOSE 8888
EXPOSE 9012

ENV SHELL=/bin/bash

# Start JupyterLab when the container runs
ADD composer/entrypoint.sh /usr/local/bin
RUN chmod +x /usr/local/bin/*.sh
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

# Recover text from PDFs whose embedded fonts lack Unicode mappings.
RUN apt-get update && apt-get install -y --no-install-recommends tesseract-ocr \
    && rm -rf /var/lib/apt/lists/*

COPY composer/runtime/ /opt/course-runtime/
ENV PYTHONPATH=/opt/course-runtime
RUN mkdir -p /usr/local/etc/jupyter/jupyter_server_config.d
COPY composer/runtime/course-runtime.json /usr/local/etc/jupyter/jupyter_server_config.d/course-runtime.json

# Keep the exact build recipe available in the learner workspace.
COPY composer/Dockerfile /opt/course-runtime/Dockerfile

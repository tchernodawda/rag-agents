# The router only talks to the Docker daemon through the mounted socket with the Docker SDK for Python, so it needs
# Python, not the Docker CLI image.
FROM python:3.11-slim

# The base image's security updates.
RUN apt-get -y update && apt-get -y upgrade && rm -rf /var/lib/apt/lists/*

WORKDIR /app
# Nothing installs packages at runtime, so pip leaves the image once they are in.
RUN pip install --no-cache-dir --root-user-action ignore --upgrade pip setuptools wheel && \
    pip install --no-cache-dir --root-user-action ignore \
        fastapi==0.165.0 uvicorn==0.54.0 docker==7.2.0 pydantic==2.14.4 requests==2.34.2 && \
    pip check && \
    python -m pip uninstall -y --root-user-action ignore pip

COPY docker_router.py .

CMD ["uvicorn", "docker_router:app", "--host", "0.0.0.0", "--port", "8070"]

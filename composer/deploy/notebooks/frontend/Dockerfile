FROM python:3.11-slim

# The base image's security updates.
RUN apt-get -y update && apt-get -y upgrade && rm -rf /var/lib/apt/lists/*

# pip install the other python requirements in the container
WORKDIR .
COPY requirements.txt requirements.txt
# Nothing installs packages at runtime, so pip leaves the image once they are in.
RUN pip install --no-cache-dir --root-user-action ignore --upgrade pip setuptools wheel && \
    pip install --no-cache-dir --root-user-action ignore -r requirements.txt && pip check && \
    python -m pip uninstall -y --root-user-action ignore pip

# copy the src code into the directory in the container
COPY . /web/

WORKDIR /web
ENV PYTHONPATH=/notebooks

ENV PYTHONUNBUFFERED 1

ENTRYPOINT gunicorn --worker-class uvicorn.workers.UvicornWorker \
  frontend_server:app \
  --workers 1 \
  --bind 0.0.0.0:8090 \
  --log-level info

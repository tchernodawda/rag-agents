# The image for the small services that run the course's own scripts: course_settings, mod, and assessment.
# Python with the base image's security updates. None of them installs packages, so the image has no pip.
FROM python:3.12-slim
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/* && \
    python -m pip uninstall -y --root-user-action ignore pip

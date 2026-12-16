FROM ghcr.io/astral-sh/uv:0.13.16 AS uv

FROM ubuntu:20.04

# Install dependencies
RUN apt-get update && apt-get install -y \
  ca-certificates \
  curl \
  rsync \
  && rm -rf /var/lib/apt/lists/*

# Install Python and the required Python modules with uv. They live under /opt
# so that the source copy into the worker home directory cannot clobber them,
# and the bytecode is compiled now because the worker user cannot write there.
COPY --from=uv /uv /uvx /bin/
ENV UV_PYTHON_INSTALL_DIR=/opt/python \
  UV_COMPILE_BYTECODE=1 \
  UV_NO_CACHE=1 \
  VIRTUAL_ENV=/opt/venv
ENV PATH="${VIRTUAL_ENV}/bin:${PATH}"
COPY ./requirements.txt /tmp/requirements.txt
RUN uv venv --python 3.11 "${VIRTUAL_ENV}" \
  && uv pip install -r /tmp/requirements.txt \
  && rm /tmp/requirements.txt

# Create non-root user
ARG UID=1000
RUN echo "Building image with \"worker\" user ID: ${UID}"
RUN useradd --create-home --shell /bin/bash worker --uid ${UID}
USER worker
WORKDIR /home/worker

# Copy in remaining server module files
COPY --chown=worker:worker ./ ./

CMD ["/bin/bash", "-c", "cd server && python3 server.py"]

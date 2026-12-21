# syntax=docker/dockerfile:1.7
FROM python:3.12-slim AS build
WORKDIR /src
ENV PIP_NO_CACHE_DIR=1 PIP_DISABLE_PIP_VERSION_CHECK=1
COPY pyproject.toml ./
COPY src ./src
RUN pip install --prefix=/install .

FROM python:3.12-slim AS runtime
ARG GIT_SHA=dev
ENV PYTHONUNBUFFERED=1 GIT_SHA=${GIT_SHA}
# pip is not needed at runtime and ships vendored libraries that show up in vulnerability scans.
RUN groupadd --system --gid 10001 app && useradd --system --uid 10001 --gid app app \
 && python -m pip uninstall --yes pip
COPY --from=build /install /usr/local
USER 10001:10001
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s CMD python -c "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://127.0.0.1:8080/healthz').status==200 else 1)"
ENTRYPOINT ["uvicorn", "inventory_api.main:app", "--host", "0.0.0.0", "--port", "8080", "--no-access-log"]

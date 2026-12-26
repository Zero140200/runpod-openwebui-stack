ARG VLLM_IMAGE=vllm/vllm-openai:v0.10.2
FROM qdrant/qdrant:v1.15.4 AS qdrant
FROM ${VLLM_IMAGE}
USER root
ARG OPEN_WEBUI_VERSION=0.6.32
COPY --from=qdrant /qdrant/qdrant /usr/local/bin/qdrant
RUN apt-get update && apt-get install -y --no-install-recommends python3-venv postgresql postgresql-client curl tini gosu tesseract-ocr poppler-utils build-essential ca-certificates && rm -rf /var/lib/apt/lists/* \
 && python3 -m venv /opt/webui && /opt/webui/bin/pip install --no-cache-dir open-webui==${OPEN_WEBUI_VERSION}
COPY scripts/start.sh /usr/local/bin/start-stack
RUN chmod 755 /usr/local/bin/start-stack
ENV DATA_DIR=/workspace/open-webui HF_HOME=/workspace/huggingface ENABLE_OLLAMA_API=false OPENAI_API_BASE_URL=http://127.0.0.1:8000/v1 WEBUI_AUTH=true
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=120s CMD curl -fsS http://127.0.0.1:8080/health || exit 1
ENTRYPOINT ["/usr/bin/tini","-g","--","/usr/local/bin/start-stack"]

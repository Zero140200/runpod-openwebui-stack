ARG VLLM_IMAGE=vllm/vllm-openai:v0.10.2
FROM qdrant/qdrant:v1.15.4 AS qdrant
FROM node:22-bookworm-slim AS node
FROM ${VLLM_IMAGE}
USER root
ARG OPEN_WEBUI_VERSION=0.6.32
ARG N8N_VERSION=1.112.0
COPY --from=qdrant /qdrant/qdrant /usr/local/bin/qdrant
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -sf /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm && apt-get update && apt-get install -y --no-install-recommends python3-venv postgresql postgresql-client curl tini gosu tesseract-ocr poppler-utils build-essential ca-certificates && rm -rf /var/lib/apt/lists/* \
 && npm install -g --omit=dev n8n@${N8N_VERSION} && npm cache clean --force \
 && python3 -m venv /opt/webui && /opt/webui/bin/pip install --no-cache-dir open-webui==${OPEN_WEBUI_VERSION} \
 && useradd -m -u 10001 workflow
COPY scripts/start.sh /usr/local/bin/start-stack
RUN chmod 755 /usr/local/bin/start-stack
ENV DATA_DIR=/workspace/open-webui HF_HOME=/workspace/huggingface ENABLE_OLLAMA_API=false OPENAI_API_BASE_URL=http://127.0.0.1:8000/v1 WEBUI_AUTH=true
EXPOSE 8080 5678
HEALTHCHECK --interval=30s --timeout=5s --start-period=120s CMD curl -fsS http://127.0.0.1:8080/health || exit 1
ENTRYPOINT ["/usr/bin/tini","-g","--","/usr/local/bin/start-stack"]

ARG VLLM_IMAGE=vllm/vllm-openai:v0.10.2
FROM ${VLLM_IMAGE}
ARG OPEN_WEBUI_VERSION=0.6.32
RUN apt-get update && apt-get install -y --no-install-recommends python3-venv && rm -rf /var/lib/apt/lists/* \
    && ln -sf "$(command -v python3)" /usr/local/bin/python \
    && python3 -m venv /opt/webui \
    && /opt/webui/bin/python -m pip install --no-cache-dir open-webui==${OPEN_WEBUI_VERSION}
COPY scripts/start.sh /usr/local/bin/start-stack
RUN chmod 755 /usr/local/bin/start-stack
ENV DATA_DIR=/workspace/open-webui HF_HOME=/workspace/huggingface ENABLE_OLLAMA_API=false OPENAI_API_BASE_URL=http://127.0.0.1:8000/v1 WEBUI_AUTH=true
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/start-stack"]

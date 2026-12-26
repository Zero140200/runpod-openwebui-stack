#!/usr/bin/env bash
set -Eeuo pipefail
case "${MODEL_PROFILE:-custom}" in
  deepseek) MODEL_ID="${MODEL_ID:-Valdemardi/DeepSeek-R1-Distill-Qwen-32B-AWQ}"; MODEL_ALIAS="${MODEL_ALIAS:-deepseek}" ;;
  nemotron) : "${MODEL_ID:?Set validated Nemotron checkpoint}"; MODEL_ALIAS="${MODEL_ALIAS:-nemotron}" ;;
  custom) : "${MODEL_ID:?Set MODEL_ID}" ;;
  *) echo "Invalid MODEL_PROFILE" >&2; exit 2 ;;
esac
: "${MODEL_REVISION:?Set MODEL_REVISION to a pinned checkpoint revision}"
: "${WEBUI_SECRET_KEY:?Set a persistent secret}"
mkdir -p "$DATA_DIR" "$HF_HOME"
args=(--model "$MODEL_ID" --revision "$MODEL_REVISION" --host 127.0.0.1 --port 8000 --served-model-name "${MODEL_ALIAS:-local-model}" --max-model-len "${MODEL_CONTEXT:-8192}" --gpu-memory-utilization "${GPU_MEMORY_UTILIZATION:-0.90}")
vllm serve "$MODEL_ID" "${args[@]:2}" &
engine=$!
trap 'kill "$engine" ${ui:-} 2>/dev/null || true' EXIT
for ((i=0;i<1800;i+=5)); do
  kill -0 "$engine" || exit 1
  if python -c 'import urllib.request; urllib.request.urlopen("http://127.0.0.1:8000/health",timeout=2)' 2>/dev/null; then break; fi
  sleep 5
done
python -c 'import urllib.request; urllib.request.urlopen("http://127.0.0.1:8000/health",timeout=2)'
export OPENAI_API_KEY=local-only
/opt/webui/bin/open-webui serve --host 0.0.0.0 --port 8080 &
ui=$!
wait -n "$engine" "$ui"

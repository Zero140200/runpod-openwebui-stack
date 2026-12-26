#!/usr/bin/env bash
set -Eeuo pipefail
: "${MODEL_ID:?Set checkpoint}"
: "${MODEL_REVISION:?Set checkpoint revision}"
: "${WEBUI_SECRET_KEY:?Set persistent secret}"
: "${N8N_ENCRYPTION_KEY:?Set persistent encryption key}"
: "${POSTGRES_PASSWORD:?Set database password}"
: "${INFERENCE_KEY:?Set inference key}"
# Hex passwords avoid URL escaping and SQL injection.
[[ "$POSTGRES_PASSWORD" =~ ^[a-fA-F0-9]{32,}$ ]] || { echo "POSTGRES_PASSWORD must be at least 32 hex characters"; exit 2; }
pids=()
pgbin="$(pg_config --bindir)"
pgdata=/workspace/postgres
cleanup() {
  for pid in "${pids[@]}"; do kill "$pid" 2>/dev/null || true; done
  gosu postgres "$pgbin/pg_ctl" -D "$pgdata" -m fast stop 2>/dev/null || true
  wait || true
}
trap cleanup EXIT
trap 'exit 143' TERM INT
mkdir -p "$DATA_DIR" "$HF_HOME" "$pgdata" /workspace/qdrant /workspace/n8n /run/postgresql
chown postgres:postgres "$pgdata" /run/postgresql
chmod 700 "$pgdata"
chown workflow:workflow /workspace/n8n
if [[ ! -s "$pgdata/PG_VERSION" ]]; then
  gosu postgres "$pgbin/initdb" -D "$pgdata" --auth-local=peer --auth-host=scram-sha-256
fi
gosu postgres "$pgbin/pg_ctl" -D "$pgdata" -o "-h 127.0.0.1 -p 5432" -w start
for db in webui n8n; do
  gosu postgres psql -v ON_ERROR_STOP=1 -v role="$db" -v pw="$POSTGRES_PASSWORD" <<'SQL'
SELECT format('CREATE ROLE %I LOGIN', :'role') WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname=:'role') \gexec
SELECT format('ALTER ROLE %I PASSWORD %L', :'role', :'pw') \gexec
SELECT format('CREATE DATABASE %I OWNER %I', :'role', :'role') WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname=:'role') \gexec
SQL
done
export QDRANT__STORAGE__STORAGE_PATH=/workspace/qdrant QDRANT__SERVICE__HOST=127.0.0.1
qdrant & pids+=("$!")
for ((i=0;i<60;i++)); do curl -fsS http://127.0.0.1:6333/readyz && break; sleep 2; done
curl -fsS http://127.0.0.1:6333/readyz
export VECTOR_DB=qdrant QDRANT_URI=http://127.0.0.1:6333
export DATABASE_URL="postgresql://webui:$POSTGRES_PASSWORD@127.0.0.1:5432/webui"
export OPENAI_API_KEY="$INFERENCE_KEY"
/opt/webui/bin/open-webui serve --host 0.0.0.0 --port 8080 & pids+=("$!")
export DB_TYPE=postgresdb DB_POSTGRESDB_HOST=127.0.0.1 DB_POSTGRESDB_DATABASE=n8n DB_POSTGRESDB_USER=n8n DB_POSTGRESDB_PASSWORD="$POSTGRES_PASSWORD"
export N8N_USER_FOLDER=/workspace/n8n N8N_LISTEN_ADDRESS=127.0.0.1 N8N_DIAGNOSTICS_ENABLED=false
gosu workflow n8n start & pids+=("$!")
vllm serve "$MODEL_ID" --revision "$MODEL_REVISION" --host 127.0.0.1 --port 8000 --api-key "$INFERENCE_KEY" --served-model-name "${MODEL_ALIAS:-local-model}" --max-model-len "${MODEL_CONTEXT:-8192}" --gpu-memory-utilization "${GPU_MEMORY_UTILIZATION:-0.90}" & pids+=("$!")
wait -n "${pids[@]}"
exit 1

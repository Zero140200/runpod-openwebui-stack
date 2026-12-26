# runpod-openwebui-stack

Open WebUI and vLLM integration targeting RunPod NVIDIA A40. One active model at a time; Nemotron and DeepSeek checkpoint validation pending.

Candidate image target: `ghcr.io/zero140200/runpod-openwebui-stack:candidate`.

Do not deploy until CI succeeds, image publication is verified, and runtime configuration is supplied. GPU inference requires separate validation.

See `.env.example` and `docs/BUILD_REQUIREMENTS.md`. Never commit secrets or private documents.

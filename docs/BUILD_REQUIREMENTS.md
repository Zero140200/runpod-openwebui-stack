# Build requirements

Status: bootstrap; not deployable yet.

Target: RunPod A40 48 GB, independent Open WebUI and vLLM stack. Nemotron and DeepSeek exact checkpoint revisions and quantization require validation. Serve one GPU model at a time until concurrent capacity is demonstrated. Ollama fallback disabled.

## Acceptance gates

- Pin upstream images and compatible CUDA/PyTorch/vLLM dependencies; verify installed versions and imports.
- Build a standalone image with authenticated Open WebUI ingress and internal inference endpoints.
- Persist application state, model cache, Qdrant, PostgreSQL and n8n data on validated storage. Reject unsupported filesystem semantics.
- Test service readiness, authenticated access, model discovery, real GPU inference, switching, retrieval and restart persistence.
- Keep secrets and private data out of source, image layers, CI logs and public endpoints.
- Publish only after CI build and smoke tests pass; record image digest. GPU runtime validation is a separate gate.

No legacy repository or deployment is a build dependency.

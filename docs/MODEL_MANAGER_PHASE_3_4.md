# M'RICHE AI Model Manager — Phases 3 and 4

## Phase 3: resource checks, generation test and activation

The runtime layer adds:
- `GET /api/v1/model-manager/resources`: CPU count, detected RAM, storage free space and readiness checks.
- `POST /api/v1/model-manager/installations/{id}/test`: loads the local checkpoint with its isolated Python environment and performs a bounded CPU text generation (maximum 128 new tokens, 4,000-character prompt).
- `GET /api/v1/model-manager/installations/{id}/test`: reads the last test result.
- `POST /api/v1/model-manager/installations/{id}/activate`: selects a model only if its last generation test passed and its installation still exists.
- `GET /api/v1/model-manager/active`: current selected model.
- `POST /api/v1/model-manager/generate`: generates with the active model.

The runtime uses a subprocess and local-only Transformers loading. It does not fetch model weights during a test and does not enable arbitrary remote model code. The process is isolated per request and loads the checkpoint again for each generation; this is a correctness-first CPU implementation, not a warm resident inference server. A future serving runtime can keep models loaded to reduce latency.

The generation test checks a small prompt and is not a benchmark or a guarantee of production throughput. It requires enough RAM, disk, CPU time and an already-installed checkpoint. It may fail on a free or resource-constrained host.

## Phase 4: registry, model switching, monitoring and diagnostics

- `GET /api/v1/model-manager/registry`: lists all installations, last test state, active selection and detected model-config capability hints.
- Activating another successfully tested installation switches the single active-model pointer.
- `GET /api/v1/model-manager/monitoring`: reports resource and installation counts.
- `GET /api/v1/model-manager/diagnostics`: summarizes resource readiness and active model.
- Flutter Model Manager displays the active selection, installed registry count, memory/disk information and test/activation actions.

Capability detection reads the downloaded model's `config.json` and labels text, vision or audio hints. This is metadata discovery only. This phase does not implement image, audio or video inference; those require compatible model architectures, processors, endpoints and sufficient compute. The current generation runtime is text-only.

## Security and deployment

All mutating operations and generation require `Authorization: Bearer MODEL_MANAGER_ADMIN_TOKEN`. Model files remain under `MODEL_MANAGER_STORAGE_DIR`; never commit them to Git or bundle them into the mobile app. The runtime refuses activation unless a generation test has passed.

For a real end-to-end test, deploy this branch to a staging Render service with a persistent disk mounted at `/var/data`, the Phase 2 environment variables, a sufficiently large instance and an installed model. Do not point the production service at this branch until CI and staging inference are verified. Render Free has no persistent disk and is not a suitable host for retaining model weights.

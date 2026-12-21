import os
from app.model_manager.schemas import RuntimeProvider

def list_providers():
    configs = [
      ("local_computer", "Ordinateur local", "local_http", "MODEL_MANAGER_LOCAL_RUNTIME_URL", "Agent local à configurer."),
      ("huggingface_space", "Hugging Face Spaces", "remote_http", "MODEL_MANAGER_HF_SPACE_URL", "URL du Space à configurer."),
      ("remote_server", "Serveur distant", "remote_http", "MODEL_MANAGER_REMOTE_RUNTIME_URL", "URL du serveur à configurer."),
    ]
    return [RuntimeProvider(provider_id=pid, name=name, kind=kind, configured=bool(os.getenv(env, "").strip()), available=False, capabilities=["model_metadata", "runtime_status"] if os.getenv(env, "").strip() else [], status_message=("Adresse configurée ; disponibilité non testée en phase 1." if os.getenv(env, "").strip() else missing)) for pid, name, kind, env, missing in configs]

def provider_exists(provider_id: str) -> bool:
    return any(p.provider_id == provider_id for p in list_providers())

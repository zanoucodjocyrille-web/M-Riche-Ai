import os

from app.model_manager.schemas import RuntimeProvider


def list_providers():
    configs = [
        (
            "local_computer",
            "Ordinateur local",
            "local_http",
            "MODEL_MANAGER_LOCAL_RUNTIME_URL",
            "Agent local à configurer.",
        ),
        (
            "huggingface_space",
            "Hugging Face Spaces",
            "remote_http",
            "MODEL_MANAGER_HF_SPACE_URL",
            "URL du Space à configurer.",
        ),
        (
            "remote_server",
            "Serveur distant",
            "remote_http",
            "MODEL_MANAGER_REMOTE_RUNTIME_URL",
            "URL du serveur à configurer.",
        ),
    ]
    providers = []
    for provider_id, name, kind, env_name, missing_message in configs:
        configured = bool(os.getenv(env_name, "").strip())
        providers.append(
            RuntimeProvider(
                provider_id=provider_id,
                name=name,
                kind=kind,
                configured=configured,
                available=False,
                capabilities=["model_metadata", "runtime_status"] if configured else [],
                status_message=(
                    "Adresse configurée ; disponibilité non testée en phase 1."
                    if configured
                    else missing_message
                ),
            )
        )
    return providers


def provider_exists(provider_id: str) -> bool:
    return any(provider.provider_id == provider_id for provider in list_providers())

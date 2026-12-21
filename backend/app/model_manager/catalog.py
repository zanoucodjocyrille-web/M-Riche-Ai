from app.model_manager.schemas import ModelCatalogEntry


# Starter catalogue only: no checkpoint is claimed to be installed or license-cleared.
CATALOG = (
    ModelCatalogEntry(
        model_id="Qwen/Qwen3-0.6B",
        name="Qwen3 0.6B",
        family="Qwen",
        publisher="Alibaba",
        source="https://huggingface.co/Qwen/Qwen3-0.6B",
        parameter_count="0.6B",
        supported_runtimes=["transformers"],
        supported_formats=["safetensors"],
        license_status="verify_checkpoint_license",
        description="Petit modèle Qwen3, candidat de référence pour les premiers essais.",
    ),
    ModelCatalogEntry(
        model_id="Qwen/Qwen3-1.7B",
        name="Qwen3 1.7B",
        family="Qwen",
        publisher="Alibaba",
        source="https://huggingface.co/Qwen/Qwen3-1.7B",
        parameter_count="1.7B",
        supported_runtimes=["transformers"],
        supported_formats=["safetensors"],
        license_status="verify_checkpoint_license",
        description="Modèle Qwen3 intermédiaire ; ressources à vérifier.",
    ),
    ModelCatalogEntry(
        model_id="meta-llama/Llama-3.2-1B-Instruct",
        name="Llama 3.2 1B Instruct",
        family="Llama",
        publisher="Meta",
        source="https://huggingface.co/meta-llama/Llama-3.2-1B-Instruct",
        parameter_count="1B",
        supported_runtimes=["transformers"],
        supported_formats=["safetensors"],
        license_status="access_and_license_review_required",
        description="Accès au dépôt et conditions Meta à vérifier.",
    ),
    ModelCatalogEntry(
        model_id="deepseek-ai/DeepSeek-R1-Distill-Qwen-1.5B",
        name="DeepSeek R1 Distill Qwen 1.5B",
        family="DeepSeek",
        publisher="DeepSeek",
        source="https://huggingface.co/deepseek-ai/DeepSeek-R1-Distill-Qwen-1.5B",
        parameter_count="1.5B",
        supported_runtimes=["transformers"],
        supported_formats=["safetensors"],
        license_status="verify_checkpoint_license",
        description="Modèle de raisonnement distillé ; performances à mesurer.",
    ),
    ModelCatalogEntry(
        model_id="microsoft/Phi-4-mini-instruct",
        name="Phi-4 mini Instruct",
        family="Phi",
        publisher="Microsoft",
        source="https://huggingface.co/microsoft/Phi-4-mini-instruct",
        parameter_count="3.8B",
        supported_runtimes=["transformers"],
        supported_formats=["safetensors"],
        license_status="verify_checkpoint_license",
        description="Modèle compact orienté instructions ; ressources à évaluer.",
    ),
    ModelCatalogEntry(
        model_id="google/gemma-3-1b-it",
        name="Gemma 3 1B IT",
        family="Gemma",
        publisher="Google",
        source="https://huggingface.co/google/gemma-3-1b-it",
        parameter_count="1B",
        supported_runtimes=["transformers"],
        supported_formats=["safetensors"],
        license_status="access_and_license_review_required",
        description="Conditions d'accès et d'utilisation à vérifier.",
    ),
)


def list_models(query: str | None = None, family: str | None = None):
    items = list(CATALOG)
    if query:
        needle = query.casefold()
        items = [
            model
            for model in items
            if needle in model.model_id.casefold()
            or needle in model.name.casefold()
            or needle in model.publisher.casefold()
        ]
    if family:
        items = [model for model in items if model.family.casefold() == family.casefold()]
    return items


def get_model(model_id: str):
    return next((model for model in CATALOG if model.model_id == model_id), None)

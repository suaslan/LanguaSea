"""Privacy feature configuration."""

import os


def ai_writing_consent_enabled() -> bool:
    return os.getenv("AI_WRITING_CONSENT_ENABLED", "").strip().lower() == "true"

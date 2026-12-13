"""Agent settings, read from environment variables.

The code holds no environment-specific values: anything that differs between dev
and staging must be set explicitly, and a missing or invalid value stops the agent
at startup with one message listing every problem.

Locally `adk web` / `adk run` load sales_analyst/.env (see .env.example).
On Cloud Run, Terraform sets the same variables on the service.

GOOGLE_GENAI_USE_VERTEXAI, GOOGLE_CLOUD_PROJECT and GOOGLE_CLOUD_LOCATION are read by
the google-genai SDK itself. They are only checked here, so that a missing one fails
at startup instead of at the first model call with a less obvious error.
"""

from __future__ import annotations

import os
from collections.abc import Mapping
from dataclasses import dataclass
from enum import StrEnum
from functools import cache
from urllib.parse import urlsplit


class AppEnv(StrEnum):
    DEV = "dev"
    STAGING = "staging"


class ConfigError(RuntimeError):
    """The environment is missing settings or has invalid ones."""


@dataclass(frozen=True, slots=True)
class Settings:
    app_env: AppEnv
    model: str
    toolbox_url: str
    toolset: str

    @classmethod
    def from_env(cls, env: Mapping[str, str] | None = None) -> Settings:
        """Build settings from `env` (default: os.environ). Raises ConfigError."""
        env = os.environ if env is None else env
        errors: list[str] = []

        def value(name: str) -> str:
            return env.get(name, "").strip()

        def required(name: str) -> str:
            if not (v := value(name)):
                errors.append(f"{name} is not set")
            return v

        # Read by the google-genai SDK; checked only.
        if value("GOOGLE_GENAI_USE_VERTEXAI").lower() not in {"true", "1"}:
            errors.append(
                "GOOGLE_GENAI_USE_VERTEXAI must be True (the agent uses Gemini on Vertex AI)"
            )
        required("GOOGLE_CLOUD_PROJECT")
        required("GOOGLE_CLOUD_LOCATION")

        app_env = None
        if raw_env := required("APP_ENV"):
            try:
                app_env = AppEnv(raw_env.lower())
            except ValueError:
                allowed = ", ".join(e.value for e in AppEnv)
                errors.append(f"APP_ENV={raw_env!r} is not one of: {allowed}")

        model = required("GEMINI_MODEL")

        toolbox_url = required("TOOLBOX_URL").rstrip("/")
        if toolbox_url:
            url = urlsplit(toolbox_url)
            if url.scheme not in {"http", "https"} or not url.netloc:
                errors.append(f"TOOLBOX_URL={toolbox_url!r} must be an http(s) URL")
            elif url.path.endswith("/mcp"):
                errors.append("TOOLBOX_URL must be the server base URL, without /mcp")
            elif app_env is AppEnv.STAGING and url.scheme != "https":
                errors.append("TOOLBOX_URL must use https outside dev")

        # Same in every environment, so a default is fine here.
        toolset = value("TOOLSET") or "sales"

        if errors:
            details = "\n".join(f"  - {e}" for e in errors)
            raise ConfigError(
                "Invalid agent configuration (locally: sales_analyst/.env, "
                f"see .env.example; on Cloud Run: service env vars):\n{details}"
            )

        assert app_env is not None  # every error path above appends to errors
        return cls(
            app_env=app_env, model=model, toolbox_url=toolbox_url, toolset=toolset
        )


@cache
def get_settings() -> Settings:
    """Settings for this process, read once on first use."""
    return Settings.from_env()

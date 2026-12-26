"""Ligação opcional dos agentes com um modelo de IA servido por HTTP (protocolo do Ollama).

Sem AETHERFALL_LLM_URL e AETHERFALL_LLM_MODEL definidas, nada muda: o pipeline segue offline e determinístico.
"""

from __future__ import annotations

from typing import Callable
import json
import os
import urllib.request

LlmHook = Callable[[str], str]
TIMEOUT_SECONDS = 60


def hook_from_environment() -> LlmHook | None:
    """Devolve uma função pergunta -> texto, ou None quando nenhum modelo foi configurado."""
    url = os.environ.get("AETHERFALL_LLM_URL", "").rstrip("/")
    model = os.environ.get("AETHERFALL_LLM_MODEL", "")
    if not url or not model:
        return None

    def ask(prompt: str) -> str:
        body = json.dumps({"model": model, "prompt": prompt, "stream": False, "format": "json"}).encode("utf-8")
        request = urllib.request.Request(f"{url}/api/generate", data=body, headers={"Content-Type": "application/json"})
        with urllib.request.urlopen(request, timeout=TIMEOUT_SECONDS) as response:
            return json.loads(response.read())["response"]

    return ask

#!/usr/bin/env bash
set -euo pipefail

# Script de inicialização do projeto Aetherfall: Crônicas de Valen
# Executa todos os agentes em ordem de dependência, gera os JSONs para Godot 4
# e roda o Agente de Análise e Testes (QA).

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

if ! command -v python3 >/dev/null 2>&1; then
  echo "[ERRO] python3 não encontrado. Instale Python 3.10+ para rodar o pipeline."
  exit 1
fi

echo "============================================================"
echo "  Aetherfall: Crônicas de Valen — Bootstrap Multi-Agente"
echo "============================================================"
echo "Diretório: $PROJECT_ROOT"
echo ""

python3 agents/orchestrator.py \
  --output-dir "$PROJECT_ROOT/godot_project/data" \
  --reports-dir "$PROJECT_ROOT/reports" \
  --seed "${1:-42}"

echo ""
echo "Próximos passos:"
echo "  1. Leia docs/GUIA_MESTRE.md"
echo "  2. Leia docs/ASSETS_E_DIRECAO_DE_ARTE.md para baixar os packs CC0/grátis"
echo "  3. Abra godot_project/project.godot no Godot 4.3+ (ou superior)"
echo "  4. Confira reports/RELATORIO_PIPELINE.md para o status de QA"

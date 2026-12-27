# ml-eval-service

> **Learning project.** This repository is built as a hands-on exercise while
> learning Python from a Go background (ML + CLI + pytest + FastAPI track).

A CLI tool and HTTP service for evaluating ML models. Both surfaces are thin
wrappers over a shared `core` layer.

## Features

- **CLI** — evaluate a model on a dataset and emit a JSON report
- **REST API** — online inference and a healthcheck endpoint
- **Shared core** — model loading, prediction and metrics live in `core/`
- **Tests** — unit tests for `core/`, `CliRunner` for the CLI, `TestClient` for the API
- **CI** — `ruff` + `ty` + `pytest` + `docker build` on every push
- **Docker** — multi-stage build, non-root user, `uvicorn`

## Stack

| Layer | Tool |
|---|---|
| Language | Python 3.12 |
| Dependencies | `uv` |
| CLI | `Typer` + `Rich` |
| API | `FastAPI` + `Pydantic` v2 + `uvicorn` |
| ML | `scikit-learn`, `pandas`, `numpy` (optionally `PyTorch`) |
| Tests | `pytest`, `pytest-cov`, `httpx` |
| Quality | `ruff`, `ty` |
| CI/CD | GitHub Actions |

## Install

```bash
# Install uv (if not already installed)
curl -LsSf https://astral.sh/uv/install.sh | sh

# Clone and install dependencies
git clone https://github.com/dsehmin/ml-eval-service.git
cd ml-eval-service
uv sync --all-extras
```

## Usage

### CLI

Evaluate a model on a test dataset:

```bash
ml-eval evaluate \
  --model artifacts/model.pkl \
  --data data/test.csv \
  --target label \
  --output report.json
```

Generate a text with mini-GPT.

```bash
mml-eval evaluate \
  --model artifacts/gpt.pt \
  --data data/prompts.txt \
  --task generate
```

Help:

```bash
ml-eval --help
ml-eval evaluate --help
```

**CLI contract:**

- `stdout` — data only (JSON, report)
- `stderr` — diagnostics, progress, errors
- Exit codes:
  - `0` — success
  - `1` — runtime error (model failed to load, file not found)
  - `2` — usage error (invalid arguments)
- Settings precedence: `CLI flags > environment variables > config file > defaults`

### API

Start the service:

```bash
uvicorn ml_eval_service.api:app --reload --port 8000
```

Inference:

```bash
curl -X POST http://localhost:8000/predict \
  -H "Content-Type: application/json" \
  -d '{"features": {"sepal_length": 5.1, "sepal_width": 3.5, "petal_length": 1.4, "petal_width": 0.2}}'
```

Response:

```json
{
  "label": "setosa",
  "confidence": 0.98,
  "model_version": "0.1.0"
}
```

```bash
curl -X POST http://localhost:8000/generate \
  -H "Content-Type: application/json" \
  -d '{"prompt": "to be or not", "max_tokens": 20, "temperature": 0.0}'
```

Response:

```json
{
  "id": "cmpl-77",
  "choices": [
    {
      "index": 0,
      "message": {"role": "assistant", "content": "Возвращает число строк в файле."},
      "finish_reason": "stop"
    }
  ],
  "usage": {"prompt_tokens": 24, "completion_tokens": 6, "total_tokens": 30},
  "system_fingerprint": "fp_44709d6fcb"
}
```

Readiness check (model loaded):

```bash
curl http://localhost:8000/health
```

```json
{"status": "ok", "model_loaded": true}
```

Swagger UI: `http://localhost:8000/docs`
OpenAPI JSON: `http://localhost:8000/openapi.json`

## Project layout

```
ml-eval-service/
├── src/
│   └── ml_eval_service/
│       ├── __init__.py
│       ├── core/           # shared logic — no CLI/API dependencies
│       │   ├── loader.py   # model and data loading
│       │   ├── predict.py  # prediction
│       │   ├── generate.py # Mini-GPT
│       │   └── metrics.py  # metrics and report
│       ├── cli.py          # Typer wrapper over core/
│       ├── api.py          # FastAPI wrapper over core/
│       └── schemas.py      # Pydantic models
├── tests/
│   ├── conftest.py         # shared fixtures (model, data)
│   ├── test_core.py
│   ├── test_cli.py         # CliRunner
│   └── test_api.py         # TestClient
├── data/                   # test datasets (not committed, see .gitignore)
├── artifacts/              # trained models
├── Dockerfile
├── pyproject.toml
├── .github/workflows/ci.yml
└── README.md
```

Design note: `core/` knows nothing about `Typer` or `FastAPI`. Both surfaces
are thin wrappers. `src/`-layout prevents accidental imports from the working
directory and forces the package to be installed via `uv sync`.

## Development

### Git hooks

```bash
uv run pre-commit install
```

### Tests

```bash
# All tests
pytest

# With coverage
pytest --cov=ml_eval_service --cov-report=term-missing

# Core unit tests only
pytest tests/test_core.py

# CLI tests only
pytest tests/test_cli.py
```

Coverage target: **≥ 80%**.

### Lint and type check

```bash
make lint
```

### Docker

```bash
# Build
docker build -t ml-eval-service:latest .

# Run
docker run --rm -p 8000:8000 ml-eval-service:latest
```

## CI

`.github/workflows/ci.yml` runs on every push and PR:

1. `ruff check .`
2. `ty src/`
3. `pytest --cov=ml_eval_service --cov-fail-under=80`
4. `docker build`

## Configuration

Environment variables (all optional):

| Variable | Default | Purpose |
|---|---|---|
| `ML_EVAL_MODEL_PATH` | `artifacts/model.pkl` | Path to the model |
| `ML_EVAL_LOG_LEVEL` | `INFO` | Log level |
| `ML_EVAL_PORT` | `8000` | API port |

## License

MIT

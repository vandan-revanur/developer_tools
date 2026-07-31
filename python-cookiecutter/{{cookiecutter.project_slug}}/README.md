# {{cookiecutter.project_name}}

{{cookiecutter.description}}

## Setup

```bash
# Install uv (if not already installed)
curl -LsSf https://astral.sh/uv/install.sh | sh

# Create virtual environment and install dependencies
uv sync

# Install pre-commit hooks
uv run pre-commit install --install-hooks
uv run pre-commit install --hook-type pre-push

# Initialise detect-secrets baseline (first time only)
uv run detect-secrets scan > .secrets.baseline
```

## Running tests

```bash
# Unit tests with coverage
uv run pytest tests/unit/ -n auto --cov={{cookiecutter.package_name}} --cov-report=term-missing

# Integration tests
uv run pytest tests/integration/

# All tests
uv run pytest
```

## Linting & formatting

```bash
uv run ruff check .        # lint
uv run ruff format .       # format
uv run mypy {{cookiecutter.package_name}}/  # type-check
```

## Project structure

```
{{cookiecutter.project_slug}}/
├── {{cookiecutter.package_name}}/   # source code
├── tests/
│   ├── unit/                        # fast, isolated
│   └── integration/                 # cross-component
├── .github/workflows/ci.yml         # CI pipeline
├── .pre-commit-config.yaml          # pre-commit hooks
├── pyproject.toml                   # project config
└── README.md
```


run:
	uv run ml-eval-service

fmt:
	uv run ruff format .

lint:
	uv run ruff check .
	uv run ruff format --check .
	uv run ty check .

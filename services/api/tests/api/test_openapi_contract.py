import json
from pathlib import Path

from app.main import create_app

REPOSITORY_ROOT = Path(__file__).resolve().parents[4]


def test_openapi_matches_committed_contract() -> None:
    snapshot_path = REPOSITORY_ROOT / "contracts/openapi.json"
    snapshot = json.loads(snapshot_path.read_text(encoding="utf-8"))

    assert create_app().openapi() == snapshot

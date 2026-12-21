import json
from pathlib import Path

import httpx

from app.core.config import Settings
from app.main import create_app

REPOSITORY_ROOT = Path(__file__).resolve().parents[4]


async def test_admin_web_hosting_serves_assets_and_preserves_api_errors(
    configured_settings: Settings,
    tmp_path: Path,
) -> None:
    admin_dir = tmp_path / "admin_web"
    (admin_dir / "assets").mkdir(parents=True)
    (admin_dir / "index.html").write_text("<html>admin</html>", encoding="utf-8")
    (admin_dir / "assets" / "app.js").write_text("console.log('ok');", encoding="utf-8")

    app = create_app(configured_settings.model_copy(update={"admin_web_dir": admin_dir}))
    snapshot = json.loads((REPOSITORY_ROOT / "contracts/openapi.json").read_text(encoding="utf-8"))
    assert app.openapi() == snapshot

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://testserver") as client:
        index_res = await client.get("/")
        assert index_res.status_code == 200
        assert "<html>admin</html>" in index_res.text

        asset_res = await client.get("/assets/app.js")
        assert asset_res.status_code == 200
        assert "console.log('ok');" in asset_res.text

        spa_res = await client.get("/dashboard/students")
        assert spa_res.status_code == 200
        assert "<html>admin</html>" in spa_res.text

        missing_asset = await client.get("/assets/missing.js")
        assert missing_asset.status_code == 404

        api_missing = await client.get("/api/v1/does-not-exist")
        assert api_missing.status_code == 404
        assert api_missing.headers["content-type"].startswith("application/problem+json")
        assert api_missing.json()["code"] == "not_found"

from fastapi.testclient import TestClient

from inventory_api.main import create_app


def client() -> TestClient:
    return TestClient(create_app())


def test_probes() -> None:
    c = client()
    assert c.get("/healthz").json() == {"status": "ok"}
    assert c.get("/readyz").status_code == 200


def test_readiness_can_fail() -> None:
    app = create_app()
    app.state.ready = False
    assert TestClient(app).get("/readyz").status_code == 503


def test_item_lifecycle() -> None:
    c = client()
    created = c.post("/api/items", json={"name": "sensor", "quantity": 3})
    assert created.status_code == 201
    item_id = created.json()["id"]
    assert c.get(f"/api/items/{item_id}").json()["name"] == "sensor"
    assert len(c.get("/api/items").json()) == 1
    assert c.delete(f"/api/items/{item_id}").status_code == 204
    assert c.get(f"/api/items/{item_id}").status_code == 404


def test_validation_rejects_negative_quantity() -> None:
    assert client().post("/api/items", json={"name": "x", "quantity": -1}).status_code == 422


def test_metrics_exposed() -> None:
    c = client()
    c.get("/healthz")
    body = c.get("/metrics").text
    assert "http_requests_total" in body
    assert "http_request_duration_seconds" in body

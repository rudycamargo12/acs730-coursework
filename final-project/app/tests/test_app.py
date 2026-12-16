from app import app


def test_index():
    with app.test_client() as client:
        response = client.get("/")
        assert response.status_code == 200
        assert response.json["service"] == "backend-api"


def test_healthz():
    with app.test_client() as client:
        response = client.get("/healthz")
        assert response.status_code == 200
        assert response.json["status"] == "ok"


def test_readyz():
    with app.test_client() as client:
        response = client.get("/readyz")
        assert response.status_code == 200
        assert response.json["status"] == "ready"


def test_api_status():
    with app.test_client() as client:
        response = client.get("/api/status")
        assert response.status_code == 200
        assert response.json["status"] == "healthy"
        assert "version" in response.json
        assert "environment" in response.json
        assert "hostname" in response.json
        assert "timestamp" in response.json


def test_unknown_endpoint():
    with app.test_client() as client:
        response = client.get("/invalid")
        assert response.status_code == 404

import pytest

from application.app import app


@pytest.fixture
def client():
    """Create a Flask test client."""
    app.config.update(TESTING=True)

    with app.test_client() as test_client:
        yield test_client


def test_home_page_returns_success(client):
    """Verify that the deployment dashboard loads successfully."""
    response = client.get("/")

    assert response.status_code == 200
    assert b"Golden Touch Deployment Portal" in response.data
    assert b"Blue" in response.data
    assert b"v1.0.0" in response.data


def test_health_endpoint_returns_healthy_status(client):
    """Verify that the load-balancer health endpoint works."""
    response = client.get("/health")
    data = response.get_json()

    assert response.status_code == 200
    assert data["status"] == "healthy"
    assert data["environment"] == "Blue"
    assert data["version"] == "v1.0.0"
    assert "timestamp" in data


def test_version_endpoint_returns_deployment_details(
    client,
    monkeypatch,
):
    """Verify that deployment values can be set by the environment."""
    monkeypatch.setenv("APP_NAME", "Deployment Test Application")
    monkeypatch.setenv("APP_VERSION", "v2.0.0")
    monkeypatch.setenv("DEPLOYMENT_ENV", "Green")
    monkeypatch.setenv("INSTANCE_ID", "i-test123456")
    monkeypatch.setenv("AVAILABILITY_ZONE", "us-east-1a")
    monkeypatch.setenv(
        "RELEASE_MESSAGE",
        "Green release candidate",
    )

    response = client.get("/version")
    data = response.get_json()

    assert response.status_code == 200
    assert data["application_name"] == "Deployment Test Application"
    assert data["version"] == "v2.0.0"
    assert data["environment"] == "Green"
    assert data["instance_id"] == "i-test123456"
    assert data["availability_zone"] == "us-east-1a"
    assert data["release_message"] == "Green release candidate"


def test_unknown_route_returns_not_found(client):
    """Verify that an undefined route returns HTTP 404."""
    response = client.get("/not-a-real-route")

    assert response.status_code == 404
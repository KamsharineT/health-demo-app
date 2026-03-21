import pytest
from django.contrib.auth.models import User
from rest_framework.test import APIClient
from .models import Item


@pytest.fixture
def api_client():
    return APIClient()


@pytest.fixture
def create_user():
    def _create_user(username, password, is_staff=False, is_superuser=False):
        return User.objects.create_user(
            username=username,
            password=password,
            is_staff=is_staff,
            is_superuser=is_superuser,
        )

    return _create_user


def authenticate(api_client, username, password):
    res = api_client.post("/register/", {"username": username, "password": password})
    assert res.status_code == 201
    res = api_client.post("/login/", {"username": username, "password": password})
    assert res.status_code == 200
    access = res.data.get("access")
    assert access
    api_client.credentials(HTTP_AUTHORIZATION=f"Bearer {access}")


@pytest.mark.django_db
def test_register_and_login_flow(api_client):
    username = "testuser"
    password = "testpass123"

    # register
    r = api_client.post("/register/", {"username": username, "password": password})
    assert r.status_code == 201

    # login
    r = api_client.post("/login/", {"username": username, "password": password})
    assert r.status_code == 200
    assert "access" in r.data
    assert "refresh" in r.data


@pytest.mark.django_db
def test_health_and_items_as_staff(api_client, create_user):
    user = create_user("staffuser", "staffpass", is_staff=True)

    # login and authenticate
    r = api_client.post("/login/", {"username": "staffuser", "password": "staffpass"})
    assert r.status_code == 200
    token = r.data["access"]
    api_client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")

    # health endpoint
    r = api_client.get("/health")
    assert r.status_code == 200 and r.data == {"status": "ok"}

    # empty list initially
    r = api_client.get("/api/items")
    assert r.status_code == 200
    assert isinstance(r.data, list)

    # create item with valid payload
    payload = {
        "name": "A",
        "patient_name": "Patient X",
        "patient_age": 40,
        "discharge_date": "2099-12-31",
    }
    r = api_client.post("/api/items", payload, format="json")
    assert r.status_code == 201
    assert r.data["patient_name"] == payload["patient_name"]

    # read-back
    r = api_client.get("/api/items")
    assert r.status_code == 200
    assert any(i["patient_name"] == "Patient X" for i in r.data)


@pytest.mark.django_db
def test_items_requires_staff(api_client, create_user):
    create_user("normaluser", "pass")
    r = api_client.post("/login/", {"username": "normaluser", "password": "pass"})
    assert r.status_code == 200
    token = r.data["access"]
    api_client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")

    r = api_client.get("/api/items")
    assert r.status_code == 403


@pytest.mark.django_db
def test_delete_item_requires_superuser(api_client, create_user):
    staff = create_user("staffuser2", "pass", is_staff=True)
    item = Item.objects.create(name="item1", patient_name="p", patient_age=50, discharge_date="2099-12-31")

    r = api_client.post("/login/", {"username": staff.username, "password": "pass"})
    assert r.status_code == 200
    api_client.credentials(HTTP_AUTHORIZATION=f"Bearer {r.data['access']}")

    r = api_client.delete(f"/api/items/{item.id}/")
    assert r.status_code == 403

    admin = create_user("adminuser", "pass", is_staff=True, is_superuser=True)
    r = api_client.post("/login/", {"username": admin.username, "password": "pass"})
    assert r.status_code == 200
    api_client.credentials(HTTP_AUTHORIZATION=f"Bearer {r.data['access']}")

    r = api_client.delete(f"/api/items/{item.id}/")
    assert r.status_code == 204


@pytest.mark.django_db
def test_create_item_invalid_payload(api_client, create_user):
    create_user("staff2", "pass", is_staff=True)
    r = api_client.post("/login/", {"username": "staff2", "password": "pass"})
    token = r.data["access"]
    api_client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")

    bad_payload = {
        "name": "X",
        "patient_name": "",
        "patient_age": -5,
        "discharge_date": "2000-01-01",
    }
    r = api_client.post("/api/items", bad_payload, format="json")
    assert r.status_code == 400

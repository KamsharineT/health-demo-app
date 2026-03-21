"""
Integration smoke tests — run against a live stack (docker-compose.ci.yml).
These tests call the real HTTP server at BASE_URL, not the in-process Django test client.

Usage:
    BASE_URL=http://localhost:8000 pytest tests/integration -v
"""

import os
import json
import urllib.request
import urllib.error
import urllib.parse

BASE_URL = os.getenv("BASE_URL", "http://localhost:8000")


def _request(method, path, data=None, token=None):
    url = f"{BASE_URL}{path}"
    body = json.dumps(data).encode() if data else None
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req) as resp:
            return resp.status, json.loads(resp.read())
    except urllib.error.HTTPError as e:
        return e.code, {}


def _register_and_login(username, password, make_staff=False):
    """Register a user then log in, return access token."""
    _request("POST", "/register/", {"username": username, "password": password})
    status, body = _request("POST", "/login/", {"username": username, "password": password})
    assert status == 200, f"Login failed with HTTP {status}"
    return body["access"]


def test_server_is_reachable():
    """Server must be up — any non-5xx on /health means it is listening."""
    status, _ = _request("GET", "/health")
    assert status < 500, f"Server returned HTTP {status}, expected < 500"


def test_register_and_login():
    """A new user can register and receive JWT tokens."""
    status, body = _request("POST", "/register/", {
        "username": "smoke_reg_user",
        "password": "smoke_pass_123",
    })
    assert status == 201, f"Register returned HTTP {status}"

    status, body = _request("POST", "/login/", {
        "username": "smoke_reg_user",
        "password": "smoke_pass_123",
    })
    assert status == 200, f"Login returned HTTP {status}"
    assert "access" in body
    assert "refresh" in body


def test_items_requires_auth():
    """GET /api/items must return 401 when no token is supplied."""
    status, _ = _request("GET", "/api/items")
    assert status == 401, f"Expected 401 without token, got {status}"


def test_login_with_wrong_password():
    """Login with bad credentials must return 401."""
    status, _ = _request("POST", "/login/", {
        "username": "nonexistent_user_xyz",
        "password": "wrongpassword",
    })
    assert status == 401, f"Expected 401 for bad credentials, got {status}"


def test_token_refresh():
    """A valid refresh token must return a new access token."""
    _request("POST", "/register/", {"username": "smoke_refresh_user", "password": "pass123"})
    status, body = _request("POST", "/login/", {"username": "smoke_refresh_user", "password": "pass123"})
    assert status == 200
    refresh = body.get("refresh")
    assert refresh

    status, body = _request("POST", "/refresh/", {"refresh": refresh})
    assert status == 200, f"Token refresh returned HTTP {status}"
    assert "access" in body

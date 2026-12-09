# Güvenlik testleri (README 10.1, 11.1 "Security Test", 11.2 "başka hesabın verilerine erişemez").
# - Her özel endpoint kimliksiz istekte 401/403 verir (yeni eklenen endpoint'ler de otomatik denenir).
# - Yayında (APP_ENV=production) API belge sayfaları kapanır.

import re

from fastapi.testclient import TestClient

from app.db import get_db
from app.main import app, docs_settings

PUBLIC_PATHS = {"/"}  # herkese açık tek adres: sunucu çalışıyor mu kontrolü


def fake_db():
    # Kimlik kontrolü veritabanından önce çalışır; bu yüzden gerçek bağlantı gerekmez.
    yield None


def test_every_private_endpoint_rejects_requests_without_login():
    app.dependency_overrides[get_db] = fake_db
    try:
        client = TestClient(app)
        paths = app.openapi()["paths"]
        checked = []
        unprotected = []

        for path, operations in paths.items():
            if path in PUBLIC_PATHS:
                continue
            for method in operations:
                url = re.sub(r"\{[^}]+\}", "1", path)
                body = {} if method in ("post", "put") else None
                response = client.request(method.upper(), url, json=body)
                checked.append((method.upper(), path))
                if response.status_code not in (401, 403):
                    unprotected.append((method.upper(), path, response.status_code))

        assert len(checked) >= 20  # endpoint'ler gerçekten bulundu mu (boş listeyle geçmesin)
        assert unprotected == []
    finally:
        app.dependency_overrides.clear()


def test_api_docs_are_closed_in_production():
    assert docs_settings("production") == {
        "docs_url": None, "redoc_url": None, "openapi_url": None,
    }


def test_api_docs_stay_open_in_development():
    assert docs_settings(None) == {}
    assert docs_settings("development") == {}

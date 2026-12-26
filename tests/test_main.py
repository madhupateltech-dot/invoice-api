from fastapi.testclient import TestClient

from main import app

client = TestClient(app)


def test_create_then_list_invoice():
    created = client.post("/invoices", json={"customer": "Asha", "amount": 500})
    assert created.status_code == 201
    assert created.json()["customer"] == "Asha"
    assert created.json() in client.get("/invoices").json()


def test_missing_amount_is_rejected():
    response = client.post("/invoices", json={"customer": "Asha"})
    assert response.status_code == 422

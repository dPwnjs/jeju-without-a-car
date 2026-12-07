def test_health(client):
    assert client.get("/health").json() == {"status": "ok"}


def test_status_counts(client):
    data = client.get("/status").json()
    assert data["places"] == 36
    assert data["stops"] > 4000

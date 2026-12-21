"""FastAPI application with health probes, Prometheus metrics and a small CRUD API."""

from __future__ import annotations

import logging
import os
import time
from collections.abc import Awaitable, Callable
from threading import Lock
from uuid import UUID, uuid4

from fastapi import FastAPI, HTTPException, Request, Response, status
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest
from pydantic import BaseModel, Field

from . import __version__

logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO"),
    format='{"ts":"%(asctime)s","level":"%(levelname)s","logger":"%(name)s","msg":"%(message)s"}',
)
log = logging.getLogger("inventory_api")

REQUESTS = Counter("http_requests_total", "HTTP requests", ["method", "route", "status"])
LATENCY = Histogram("http_request_duration_seconds", "HTTP request latency", ["method", "route"])


class ItemIn(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    quantity: int = Field(ge=0, le=1_000_000)


class Item(ItemIn):
    id: UUID


class ItemStore:
    """Thread-safe in-memory store. Swappable for a database in a real deployment."""

    def __init__(self) -> None:
        self._items: dict[UUID, Item] = {}
        self._lock = Lock()

    def list(self) -> list[Item]:
        with self._lock:
            return list(self._items.values())

    def add(self, data: ItemIn) -> Item:
        item = Item(id=uuid4(), **data.model_dump())
        with self._lock:
            self._items[item.id] = item
        return item

    def get(self, item_id: UUID) -> Item | None:
        with self._lock:
            return self._items.get(item_id)

    def delete(self, item_id: UUID) -> bool:
        with self._lock:
            return self._items.pop(item_id, None) is not None


def create_app() -> FastAPI:
    app = FastAPI(title="inventory-api", version=__version__)
    store = ItemStore()
    app.state.ready = True

    @app.middleware("http")
    async def metrics_middleware(
        request: Request, call_next: Callable[[Request], Awaitable[Response]]
    ) -> Response:
        start = time.perf_counter()
        response = await call_next(request)
        route = request.scope.get("route")
        path = getattr(route, "path", "unmatched")
        LATENCY.labels(request.method, path).observe(time.perf_counter() - start)
        REQUESTS.labels(request.method, path, str(response.status_code)).inc()
        return response

    @app.get("/healthz", include_in_schema=False)
    def healthz() -> dict[str, str]:
        return {"status": "ok"}

    @app.get("/readyz", include_in_schema=False)
    def readyz(response: Response) -> dict[str, str]:
        if not app.state.ready:
            response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
            return {"status": "not-ready"}
        return {"status": "ready"}

    @app.get("/metrics", include_in_schema=False)
    def metrics() -> Response:
        return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)

    @app.get("/version")
    def version() -> dict[str, str]:
        return {"version": __version__, "commit": os.getenv("GIT_SHA", "dev")}

    @app.get("/api/items", response_model=list[Item])
    def list_items() -> list[Item]:
        return store.list()

    @app.post("/api/items", response_model=Item, status_code=status.HTTP_201_CREATED)
    def create_item(data: ItemIn) -> Item:
        item = store.add(data)
        log.info("item created id=%s", item.id)
        return item

    @app.get("/api/items/{item_id}", response_model=Item)
    def get_item(item_id: UUID) -> Item:
        item = store.get(item_id)
        if item is None:
            raise HTTPException(status_code=404, detail="item not found")
        return item

    @app.delete("/api/items/{item_id}", status_code=status.HTTP_204_NO_CONTENT)
    def delete_item(item_id: UUID) -> Response:
        if not store.delete(item_id):
            raise HTTPException(status_code=404, detail="item not found")
        return Response(status_code=status.HTTP_204_NO_CONTENT)

    return app


app = create_app()

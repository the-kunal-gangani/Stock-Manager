import logging
import threading
import time
from collections.abc import Callable
from typing import Any, Literal

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from smartapi_client import get_client

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Angel One SmartAPI Proxy", version="1.0.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


class TTLCache:
    def __init__(self) -> None:
        self._values: dict[str, tuple[float, Any]] = {}
        self._lock = threading.Lock()

    def get_or_create(
        self,
        key: str,
        ttl_seconds: float,
        factory: Callable[[], Any],
    ) -> Any:
        with self._lock:
            cached = self._values.get(key)
            now = time.monotonic()
            if cached is not None and now < cached[0]:
                return cached[1]
            value = factory()
            self._values[key] = (time.monotonic() + ttl_seconds, value)
            return value


cache = TTLCache()


def _cached_call(
    key: str,
    ttl_seconds: float,
    factory: Callable[[], Any],
) -> Any:
    try:
        return cache.get_or_create(key, ttl_seconds, factory)
    except ValueError as error:
        raise HTTPException(status_code=400, detail=str(error)) from error
    except Exception as error:
        logger.exception("SmartAPI request failed")
        raise HTTPException(
            status_code=502,
            detail="Unable to retrieve data from Angel One SmartAPI.",
        ) from error


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/indices")
def indices() -> list[dict[str, Any]]:
    return _cached_call("indices", 10, get_client().get_indices)


@app.get("/stocks")
def stocks() -> list[dict[str, Any]]:
    return _cached_call("stocks", 10, get_client().get_stocks)


@app.get("/candles/{symbol}")
def candles(
    symbol: str,
    timeframe: Literal["1D", "1W", "1M", "1Y", "ALL"] = "1D",
) -> list[dict[str, Any]]:
    return _cached_call(
        f"candles:{symbol.upper()}:{timeframe}",
        60,
        lambda: get_client().get_candles(symbol, timeframe),
    )

import json
import threading
import time
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any
from urllib.request import urlopen

import pyotp
from SmartApi import SmartConnect

from config import AngelSettings, settings

SCRIP_MASTER_URL = (
    "https://margincalculator.angelone.in/OpenAPI_File/files/"
    "OpenAPIScripMaster.json"
)
SCRIP_CACHE_PATH = Path(__file__).with_name("scrip_master_cache.json")
IST_OFFSET = timedelta(hours=5, minutes=30)


@dataclass(frozen=True)
class Instrument:
    symbol: str
    company: str
    exchange: str
    trading_symbol: str
    symbol_token: str


STOCKS = (
    ("RELIANCE-EQ", "RELIANCE", "Reliance Industries"),
    ("HDFCBANK-EQ", "HDFCBANK", "HDFC Bank"),
    ("TCS-EQ", "TCS", "Tata Consultancy Services"),
    ("TATAMOTORS-EQ", "TATAMOTORS", "Tata Motors"),
    ("INFY-EQ", "INFY", "Infosys"),
    ("ICICIBANK-EQ", "ICICIBANK", "ICICI Bank"),
    ("SBIN-EQ", "SBIN", "State Bank of India"),
    ("ITC-EQ", "ITC", "ITC Limited"),
)
INDEXES = (
    ("NIFTY 50", "Nifty 50", "NSE"),
    ("SENSEX", "SENSEX", "BSE"),
)
TIMEFRAME_INTERVALS = {
    "1D": "FIVE_MINUTE",
    "1W": "THIRTY_MINUTE",
    "1M": "ONE_HOUR",
    "1Y": "ONE_DAY",
    "ALL": "ONE_DAY",
}


def _india_now() -> datetime:
    return (datetime.now(timezone.utc) + IST_OFFSET).replace(tzinfo=None)


class SmartApiClient:
    def __init__(self, angel_settings: AngelSettings = settings) -> None:
        self._settings = angel_settings
        self._api: Any | None = None
        self._session_date: str | None = None
        self._instruments: dict[str, Instrument] | None = None
        self._instrument_date: str | None = None
        self._candles: dict[str, tuple[float, list[dict[str, Any]]]] = {}
        self._quote_snapshot: tuple[float, dict[str, dict[str, Any]]] | None = None
        self._last_candle_request = 0.0
        self._lock = threading.RLock()

    def _ensure_session(self) -> Any:
        today = _india_now().date().isoformat()
        if self._api is not None and self._session_date == today:
            return self._api

        api_key, client_id, mpin, totp_secret = (
            self._settings.require_credentials()
        )
        if self._api is None:
            self._api = SmartConnect(api_key)

        totp = pyotp.TOTP(totp_secret).now()
        response = self._api.generateSession(client_id, mpin, totp)
        if not isinstance(response, dict) or response.get("status") is not True:
            raise RuntimeError("Angel One authentication failed.")
        self._session_date = today
        self._quote_snapshot = None
        return self._api

    def _load_instruments(self) -> dict[str, Instrument]:
        today = _india_now().date().isoformat()
        if self._instruments is not None and self._instrument_date == today:
            return self._instruments

        records: list[dict[str, Any]] | None = None
        try:
            cache = json.loads(SCRIP_CACHE_PATH.read_text(encoding="utf-8"))
            if cache.get("date") == today and isinstance(cache.get("data"), list):
                records = cache["data"]
        except (FileNotFoundError, json.JSONDecodeError, OSError, AttributeError):
            records = None

        if records is None:
            with urlopen(SCRIP_MASTER_URL, timeout=30) as response:
                downloaded = json.loads(response.read().decode("utf-8"))
            if not isinstance(downloaded, list):
                raise RuntimeError("Angel One returned an invalid scrip master.")
            records = downloaded
            temporary_path = SCRIP_CACHE_PATH.with_suffix(".tmp")
            temporary_path.write_text(
                json.dumps({"date": today, "data": records}),
                encoding="utf-8",
            )
            temporary_path.replace(SCRIP_CACHE_PATH)

        instruments: dict[str, Instrument] = {}
        for tradingsymbol, symbol, company in STOCKS:
            row = self._find_record(records, tradingsymbol, "NSE")
            instruments[symbol] = Instrument(
                symbol=symbol,
                company=company,
                exchange="NSE",
                trading_symbol=str(row.get("symbol", tradingsymbol)),
                symbol_token=str(row["token"]),
            )

        for symbol, tradingsymbol, exchange in INDEXES:
            row = self._find_record(records, tradingsymbol, exchange)
            instruments[symbol] = Instrument(
                symbol=symbol,
                company=symbol,
                exchange=exchange,
                trading_symbol=str(row.get("symbol", tradingsymbol)),
                symbol_token=str(row["token"]),
            )

        self._instruments = instruments
        self._instrument_date = today
        return instruments

    @staticmethod
    def _find_record(
        records: list[dict[str, Any]],
        tradingsymbol: str,
        exchange: str,
    ) -> dict[str, Any]:
        target = tradingsymbol.casefold()
        for row in records:
            row_exchange = str(row.get("exch_seg", row.get("exchange", "")))
            row_symbol = str(row.get("symbol", row.get("tradingsymbol", "")))
            if row_exchange.upper() == exchange and row_symbol.casefold() == target:
                if row.get("token") is None:
                    break
                return row
        raise RuntimeError(
            f"Instrument {tradingsymbol} on {exchange} was not found."
        )

    def _quotes(
        self,
        instruments: list[Instrument],
    ) -> dict[str, dict[str, Any]]:
        cached = self._quote_snapshot
        if cached is not None and time.monotonic() - cached[0] < 5:
            if all(item.symbol_token in cached[1] for item in instruments):
                return cached[1]

        api = self._ensure_session()
        all_instruments = list(self._load_instruments().values())
        tokens: dict[str, list[str]] = {}
        for instrument in all_instruments:
            tokens.setdefault(instrument.exchange, []).append(
                instrument.symbol_token
            )
        response = api.getMarketData("FULL", tokens)
        if not isinstance(response, dict) or response.get("status") is not True:
            raise RuntimeError("Angel One quote request failed.")
        data = response.get("data")
        fetched = data.get("fetched", []) if isinstance(data, dict) else []
        quotes = {
            str(item.get("symbolToken", item.get("symboltoken", ""))): item
            for item in fetched
            if isinstance(item, dict)
        }
        missing = [
            item.symbol for item in instruments if item.symbol_token not in quotes
        ]
        if missing:
            raise RuntimeError(f"No quote returned for: {', '.join(missing)}.")
        self._quote_snapshot = (time.monotonic(), quotes)
        return quotes

    @staticmethod
    def _quote_values(quote: dict[str, Any]) -> tuple[float, float, float]:
        try:
            price = float(quote["ltp"])
            close = float(quote["close"])
        except (KeyError, TypeError, ValueError) as error:
            raise RuntimeError("Angel One returned an invalid quote.") from error
        change = price - close
        percent = (change / close * 100) if close else 0.0
        return price, change, percent

    def get_indices(self) -> list[dict[str, Any]]:
        with self._lock:
            instruments = self._load_instruments()
            selected = [instruments[symbol] for symbol, _, _ in INDEXES]
            quotes = self._quotes(selected)
            results = []
            for instrument in selected:
                price, change, change_percent = self._quote_values(
                    quotes[instrument.symbol_token]
                )
                results.append(
                    {
                        "symbol": instrument.symbol,
                        "price": price,
                        "change": change,
                        "changePercent": change_percent,
                    }
                )
            return results

    def get_stocks(self) -> list[dict[str, Any]]:
        with self._lock:
            instruments = self._load_instruments()
            selected = [instruments[symbol] for _, symbol, _ in STOCKS]
            quotes = self._quotes(selected)
            results = []
            for instrument in selected:
                price, change, change_percent = self._quote_values(
                    quotes[instrument.symbol_token]
                )
                candles = self.get_candles(instrument.symbol, "1D")
                results.append(
                    {
                        "symbol": instrument.symbol,
                        "company": instrument.company,
                        "price": price,
                        "change": change,
                        "changePercent": change_percent,
                        "sparkline": [
                            candle["close"] for candle in candles[-12:]
                        ],
                    }
                )
            return results

    def get_candles(
        self,
        symbol: str,
        timeframe: str,
    ) -> list[dict[str, Any]]:
        normalized_symbol = symbol.upper()
        if normalized_symbol.endswith("-EQ"):
            normalized_symbol = normalized_symbol[:-3]
        if timeframe not in TIMEFRAME_INTERVALS:
            raise ValueError(f"Unsupported timeframe: {timeframe}")

        with self._lock:
            cache_key = f"{normalized_symbol}:{timeframe}"
            cached = self._candles.get(cache_key)
            if cached is not None and time.monotonic() - cached[0] < 60:
                return cached[1]

            instruments = self._load_instruments()
            instrument = instruments.get(normalized_symbol)
            if instrument is None:
                instrument = instruments.get(symbol.upper())
            if instrument is None:
                raise ValueError(f"Unsupported symbol: {symbol}")

            now = _india_now()
            lookback = {
                "1D": timedelta(days=1),
                "1W": timedelta(days=7),
                "1M": timedelta(days=30),
                "1Y": timedelta(days=365),
                "ALL": timedelta(days=365 * 25),
            }[timeframe]
            start = now - lookback
            if timeframe == "1D":
                start = now.replace(hour=9, minute=15, second=0, microsecond=0)
                if start > now:
                    start -= timedelta(days=1)
            if timeframe == "ALL":
                start = now - timedelta(days=2000)

            elapsed = time.monotonic() - self._last_candle_request
            if elapsed < 0.36:
                time.sleep(0.36 - elapsed)
            self._last_candle_request = time.monotonic()

            response = self._ensure_session().getCandleData(
                {
                    "exchange": instrument.exchange,
                    "symboltoken": instrument.symbol_token,
                    "interval": TIMEFRAME_INTERVALS[timeframe],
                    "fromdate": start.strftime("%Y-%m-%d %H:%M"),
                    "todate": now.strftime("%Y-%m-%d %H:%M"),
                }
            )
            if not isinstance(response, dict) or response.get("status") is not True:
                raise RuntimeError(
                    f"Angel One candle request failed for {instrument.symbol}."
                )
            raw_candles = response.get("data") or []
            candles = []
            for row in raw_candles:
                if not isinstance(row, list) or len(row) < 6:
                    continue
                candles.append(
                    {
                        "timestamp": row[0],
                        "open": float(row[1]),
                        "high": float(row[2]),
                        "low": float(row[3]),
                        "close": float(row[4]),
                        "volume": int(row[5]),
                    }
                )
            self._candles[cache_key] = (time.monotonic(), candles)
            return candles


_client: SmartApiClient | None = None
_client_lock = threading.Lock()


def get_client() -> SmartApiClient:
    global _client
    with _client_lock:
        if _client is None:
            _client = SmartApiClient()
        return _client

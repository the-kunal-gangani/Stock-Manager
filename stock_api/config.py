import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

load_dotenv(Path(__file__).with_name(".env"))


@dataclass(frozen=True)
class AngelSettings:
    api_key: str | None
    client_id: str | None
    mpin: str | None
    totp_secret: str | None

    def require_credentials(self) -> tuple[str, str, str, str]:
        api_key = self.api_key
        client_id = self.client_id
        mpin = self.mpin
        totp_secret = self.totp_secret
        values = (api_key, client_id, mpin, totp_secret)
        names = (
            "ANGEL_API_KEY",
            "ANGEL_CLIENT_ID",
            "ANGEL_MPIN",
            "ANGEL_TOTP_SECRET",
        )
        missing = [name for name, value in zip(names, values) if not value]
        if missing:
            raise RuntimeError(
                f"Missing required Angel One settings: {', '.join(missing)}"
            )
        if (
            api_key is None
            or client_id is None
            or mpin is None
            or totp_secret is None
        ):
            raise RuntimeError("Angel One settings are incomplete.")
        return api_key, client_id, mpin, totp_secret


settings = AngelSettings(
    api_key=os.getenv("ANGEL_API_KEY"),
    client_id=os.getenv("ANGEL_CLIENT_ID"),
    mpin=os.getenv("ANGEL_MPIN"),
    totp_secret=os.getenv("ANGEL_TOTP_SECRET"),
)

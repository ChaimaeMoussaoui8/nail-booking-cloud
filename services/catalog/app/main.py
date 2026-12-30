from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

from app.catalog_data import EXTRAS, SERVICES
from app.logs import add_request_logging, setup_logging
from app.pricing import QuoteError, calculate_quote

logger = setup_logging("catalog")
app = FastAPI(title="Servicio de Catálogo")
add_request_logging(app, logger)


class ExtraItem(BaseModel):
    extra_id: str
    nails: int | None = None


class QuoteRequest(BaseModel):
    service_id: str
    extras: list[ExtraItem] = []


@app.get("/health")
def health():
    return {"status": "ok", "service": "catalog"}


@app.get("/services")
def list_services():
    return [{"id": key, **value} for key, value in SERVICES.items()]


@app.get("/extras")
def list_extras():
    return [{"id": key, **value} for key, value in EXTRAS.items()]


@app.post("/quote")
def quote(request: QuoteRequest):
    try:
        extras = [item.model_dump() for item in request.extras]
        return calculate_quote(request.service_id, extras)
    except QuoteError as error:
        raise HTTPException(status_code=400, detail=str(error)) from error

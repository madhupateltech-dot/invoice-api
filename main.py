from fastapi import FastAPI
from pydantic import BaseModel

app = FastAPI()

invoices = []  # in memory, so it clears on restart


class Invoice(BaseModel):
    customer: str
    amount: int


@app.get("/invoices")
def get_invoices():
    return invoices


@app.post("/invoices", status_code=201)
def create_invoice(invoice: Invoice):
    new_invoice = {"id": len(invoices) + 1, **invoice.model_dump()}
    invoices.append(new_invoice)
    return new_invoice

import os
import socket
from datetime import datetime, timezone

from flask import Flask

app = Flask(__name__)

VERSION = os.environ.get("APP_VERSION", "1.0.0")
ENVIRONMENT = os.environ.get("APP_ENV", "dev")


@app.get("/")
def index():
    return {
        "application": "Cloud Infrastructure Health Dashboard",
        "service": "backend-api",
        "version": VERSION
    }, 200


@app.get("/healthz")
def healthz():
    return {
        "status": "ok",
        "version": VERSION
    }, 200


@app.get("/readyz")
def readyz():
    return {
        "status": "ready"
    }, 200


@app.get("/api/status")
def status():
    return {
        "application": "Cloud Infrastructure Health Dashboard",
        "service": "backend-api",
        "status": "healthy",
        "version": VERSION,
        "environment": ENVIRONMENT,
        "hostname": socket.gethostname(),
        "timestamp": datetime.now(timezone.utc).isoformat()
    }, 200

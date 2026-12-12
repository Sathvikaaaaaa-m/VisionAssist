"""HTTP route definitions for VisionAssist backend."""

from __future__ import annotations

import uuid

from fastapi import APIRouter, Depends, File, Request, UploadFile
from fastapi.concurrency import run_in_threadpool

from app.core.concurrency import AnalysisConcurrencyLimiter
from app.core.config import Settings, get_settings
from app.core.exceptions import PayloadTooLargeError
from app.schemas.response import AnalyzeResponse, HealthResponse
from app.services.analysis_service import AnalysisService

router = APIRouter()

_READ_CHUNK_SIZE = 1024 * 1024  # 1 MiB


def get_analysis_service(request: Request) -> AnalysisService:
    """Return the application's reusable AnalysisService instance."""
    service: AnalysisService | None = getattr(request.app.state, "analysis_service", None)
    if service is None:
        settings = get_settings()
        service = AnalysisService(settings=settings)
        request.app.state.analysis_service = service
    return service


def get_analysis_limiter(request: Request) -> AnalysisConcurrencyLimiter:
    """Return the process-local analysis concurrency limiter."""
    limiter: AnalysisConcurrencyLimiter | None = getattr(
        request.app.state, "analysis_limiter", None
    )
    if limiter is None:
        settings = getattr(request.app.state, "settings", None) or get_settings()
        limiter = AnalysisConcurrencyLimiter(
            max_concurrent=settings.max_concurrent_analyses,
            timeout_seconds=settings.analysis_queue_timeout_seconds,
        )
        request.app.state.analysis_limiter = limiter
    return limiter


async def _read_upload_bounded(
    upload: UploadFile,
    max_bytes: int,
    max_mb: int,
    request_id: str,
) -> bytes:
    """Read an uploaded file in chunks, aborting early if it exceeds max_bytes."""
    chunks: list[bytes] = []
    total_read = 0
    while True:
        chunk = await upload.read(_READ_CHUNK_SIZE)
        if not chunk:
            break
        total_read += len(chunk)
        if total_read > max_bytes:
            raise PayloadTooLargeError(max_size_mb=max_mb, request_id=request_id)
        chunks.append(chunk)
    return b"".join(chunks)


@router.get("/health", response_model=HealthResponse, tags=["System"])
async def health_check(settings: Settings = Depends(get_settings)) -> HealthResponse:
    """Return service health status and version metadata."""
    return HealthResponse(
        status="healthy",
        service=settings.app_name,
        version=settings.app_version,
    )


@router.post("/analyze", response_model=AnalyzeResponse, tags=["Analysis"])
async def analyze_image(
    request: Request,
    file: UploadFile = File(..., description="Image file (JPEG, JPG, PNG, or WebP)."),
    settings: Settings = Depends(get_settings),
    service: AnalysisService = Depends(get_analysis_service),
    limiter: AnalysisConcurrencyLimiter = Depends(get_analysis_limiter),
) -> AnalyzeResponse:
    """Validate an uploaded image and run the AI scene-analysis pipeline without blocking the event loop."""
    request_id = getattr(request.state, "request_id", None) or uuid.uuid4().hex
    try:
        image_bytes = await _read_upload_bounded(
            upload=file,
            max_bytes=settings.max_upload_size_bytes,
            max_mb=settings.max_upload_size_mb,
            request_id=request_id,
        )
    finally:
        await file.close()

    async with limiter.acquire_slot(request_id=request_id):
        return await run_in_threadpool(
            service.analyze_image,
            image_bytes=image_bytes,
            content_type=file.content_type,
            request_id=request_id,
        )

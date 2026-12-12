"""Process-local bounded concurrency limiter for CPU analysis execution."""

from __future__ import annotations

import asyncio
import logging
import math
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from app.core.exceptions import ServiceBusyError

logger = logging.getLogger("visionassist.concurrency")


class AnalysisConcurrencyLimiter:
    """Process-local semaphore limiter preventing unbounded CPU/RAM oversubscription.

    Note: This limiter enforces concurrency within a single Uvicorn/FastAPI worker
    process. Multi-worker deployments require per-worker sizing or external coordination.
    """

    def __init__(self, max_concurrent: int = 1, timeout_seconds: float = 5.0) -> None:
        if max_concurrent < 1:
            raise ValueError("max_concurrent must be at least 1.")
        if timeout_seconds < 0.0:
            raise ValueError("timeout_seconds must be non-negative.")

        self._max_concurrent = max_concurrent
        self._timeout_seconds = timeout_seconds
        self._semaphore: asyncio.Semaphore | None = None
        self._bound_loop: asyncio.AbstractEventLoop | None = None
        self._active_count = 0

    @property
    def max_concurrent(self) -> int:
        """Return configured maximum concurrent analyses per worker process."""
        return self._max_concurrent

    @property
    def timeout_seconds(self) -> float:
        """Return maximum wait time in seconds before rejecting with 503."""
        return self._timeout_seconds

    @property
    def active_count(self) -> int:
        """Return the number of currently executing analysis tasks."""
        return self._active_count

    def initialize(self) -> None:
        """Bind or reset the semaphore for the active running event loop."""
        try:
            loop = asyncio.get_running_loop()
        except RuntimeError:
            loop = None

        if loop is not None:
            self._semaphore = asyncio.Semaphore(self._max_concurrent)
            self._bound_loop = loop
        else:
            self._semaphore = None
            self._bound_loop = None
        self._active_count = 0

    def close(self) -> None:
        """Release limiter references during application shutdown."""
        self._semaphore = None
        self._bound_loop = None
        self._active_count = 0

    def _get_semaphore(self) -> asyncio.Semaphore:
        current_loop = asyncio.get_running_loop()
        if (
            self._semaphore is None
            or self._bound_loop is not current_loop
            and self._active_count == 0
        ):
            self._semaphore = asyncio.Semaphore(self._max_concurrent)
            self._bound_loop = current_loop
        return self._semaphore

    @asynccontextmanager
    async def acquire_slot(self, request_id: str | None = None) -> AsyncIterator[None]:
        """Acquire a process-local analysis slot or raise ServiceBusyError on timeout."""
        semaphore = self._get_semaphore()
        retry_after_seconds = max(1, math.ceil(self._timeout_seconds))

        if self._timeout_seconds <= 0.0 and semaphore.locked():
            logger.warning(
                "Analysis concurrency capacity exhausted; rejecting request",
                extra={"request_id": request_id},
            )
            raise ServiceBusyError(
                request_id=request_id,
                retry_after_seconds=retry_after_seconds,
            )

        acquired = False
        try:
            if self._timeout_seconds <= 0.0:
                await semaphore.acquire()
            else:
                await asyncio.wait_for(
                    semaphore.acquire(),
                    timeout=self._timeout_seconds,
                )
            acquired = True
            self._active_count += 1
            yield
        except TimeoutError as exc:
            logger.warning(
                "Timed out waiting for analysis concurrency slot",
                extra={"request_id": request_id},
            )
            raise ServiceBusyError(
                request_id=request_id,
                retry_after_seconds=retry_after_seconds,
            ) from exc
        finally:
            if acquired:
                self._active_count = max(0, self._active_count - 1)
                semaphore.release()

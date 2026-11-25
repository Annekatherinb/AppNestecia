from collections import deque
from threading import Lock
from time import monotonic

from fastapi import HTTPException

_attempts: dict[tuple[str, str], deque[float]] = {}
_lock = Lock()
_next_cleanup = 0.0


def limit(scope: str, identity: str, windows: tuple[tuple[int, int], ...]) -> None:
    """Apply rolling limits within one API process."""
    global _next_cleanup
    now = monotonic()
    with _lock:
        if now >= _next_cleanup:
            for key in list(_attempts):
                if _attempts[key][-1] <= now - 3600:
                    del _attempts[key]
            _next_cleanup = now + 60
        attempts = _attempts.setdefault((scope, identity), deque())
        cutoff = now - max(seconds for _, seconds in windows)
        while attempts and attempts[0] <= cutoff:
            attempts.popleft()
        if any(
            sum(attempt > now - seconds for attempt in attempts) >= count
            for count, seconds in windows
        ):
            raise HTTPException(429, "Demasiadas solicitudes. Intenta más tarde.")
        attempts.append(now)

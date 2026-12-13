import os

# The app requires these secrets at import time, so tests use dummy values
os.environ.setdefault("DB_PASSWORD", "test")
os.environ.setdefault("SHARED_SECRET", "test-secret")

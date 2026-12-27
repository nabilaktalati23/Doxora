# The measuring image plus Python, to call Leptonica (the library the Android app uses)
# through ctypes. Spike only.
FROM doxora-tess-bench
RUN apt-get update && apt-get install -y --no-install-recommends python3-minimal && rm -rf /var/lib/apt/lists/*

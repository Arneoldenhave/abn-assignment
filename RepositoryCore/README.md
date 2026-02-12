# RepositoryCore (Swift Package)

## What it is
RepositoryCore is a Swift Package that provides data/repository abstractions used by the Places app.

## Requirements
- Swift Package Manager
- Platforms (from `Package.swift`): iOS 13+, macOS 15+

## Run tests
From the package directory:

```bash
swift test
```

## Used by Places
Places references this package via a local path dependency (see the root `README.md` for folder layout requirements).

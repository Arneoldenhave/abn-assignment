# Submission

This submission contains:

- **Places**: iOS app (`Places/Places.xcodeproj`)
- **NetworkCore**: local Swift Package (`NetworkCore/`)
- **RepositoryCore**: local Swift Package (`RepositoryCore/`)
- **wikipedia-clean.patch**: a patch file containing only my diffs for the Wikipedia iOS repo

> Note: the app depends on the two packages via **local relative paths**, so please keep the folder layout as-is (see below).

## Folder layout (important)

```
<submission>/
  Places/
  NetworkCore/
  RepositoryCore/
  wikipedia-clean.patch
```

The Places Xcode project references the packages at:

- `../NetworkCore`
- `../RepositoryCore`

So `Places`, `NetworkCore`, and `RepositoryCore` must be siblings in the same parent directory.

## Requirements

- macOS with **Xcode** installed
- iOS Simulator (the project is set to iOS **18.5** deployment target)

## Run the Places app (Xcode)

1. Open `Places/Places.xcodeproj` in Xcode.
2. Select an iOS Simulator device.
3. Build & Run (`⌘R`).

If Xcode prompts you to resolve Swift Package dependencies, choose **Resolve** (they are local packages and should resolve immediately if the folder layout is preserved).

## Run tests

### In Xcode
- `Product → Test` (`⌘U`)

### From the command line (SwiftPM packages)
From the submission root:

```bash
cd NetworkCore && swift test
cd ../RepositoryCore && swift test
```

(Places is an Xcode project; package tests can be run independently with `swift test`.)

## Wikipedia app changes (diff-only)

`wikipedia-clean.patch` contains only the diffs for my Wikipedia iOS changes.

To apply:

```bash
# from a Wikipedia iOS repo checkout
git apply /path/to/wikipedia-clean.patch

# if Git needs more context:
git apply --3way /path/to/wikipedia-clean.patch
```

To see what the patch would change without applying:

```bash
git apply --stat /path/to/wikipedia-clean.patch
```

## Notes

- I did **not** include a full Wikipedia app repository clone—only a patch file with the diffs.
- If the patch does not apply cleanly, it usually means the target Wikipedia repo is on a different base revision than the one I developed against; `--3way` often resolves this automatically.

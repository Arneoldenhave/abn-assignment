# Places (iOS app)

## Overview
Places is an iOS app built with Xcode. It uses two local Swift Packages:

- **NetworkCore** (networking primitives / HTTP client utilities)
- **RepositoryCore** (repository/data-access layer abstractions)

The packages are referenced via **relative paths**, so the folder layout matters.

## Requirements
- Xcode on macOS
- iOS Simulator
- The project’s deployment target is set to **iOS 18.5**

## Open & run
1. Open `Places.xcodeproj` in Xcode.
2. Select an iOS Simulator device.
3. Build & Run (`⌘R`).

If Xcode asks to resolve packages:
- Choose **Resolve Package Dependencies**.
- If it cannot find the packages, confirm this layout:

```
<parent>/
  Places/
  NetworkCore/
  RepositoryCore/
```

## Running tests
- In Xcode: `Product → Test` (`⌘U`).

## Package wiring (local)
In Xcode, the Places project uses local package references pointing to:

- `../NetworkCore`
- `../RepositoryCore`

If you move folders around, you may need to remove and re-add the package references:
- Project Navigator → **Package Dependencies** → remove broken entries
- `File → Add Package Dependencies…` → **Add Local…** → select `NetworkCore` / `RepositoryCore`

## Troubleshooting
- **Build fails after moving folders**: restore the sibling folder layout or re-add local packages.
- **Package resolution errors**: `File → Packages → Reset Package Caches`, then resolve again.

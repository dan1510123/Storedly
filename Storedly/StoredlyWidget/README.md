# Stored — Total Value Widget

This folder holds the WidgetKit extension source. The Swift code is complete, but a
**widget extension is a separate Xcode target**, which must be created in the Xcode GUI
(it can't be added safely by hand-editing `project.pbxproj`). The app already writes its
data to the shared App Group via `WidgetDataWriter`, so once the target exists the widget
works with no further code changes.

## One-time setup in Xcode

1. **Add the target**
   - File → New → Target… → **Widget Extension**
   - Product Name: `StoredlyWidget`
   - Uncheck "Include Live Activity" and "Include Configuration App Intent" (this is a static widget)
   - Finish. When prompted, **do not** activate the new scheme is optional.

2. **Use these source files**
   - Xcode generates a starter `StoredlyWidget.swift` / bundle. Delete the generated
     `.swift` files and instead add the files in this folder to the new target:
     - `StoredlyWidgetBundle.swift`
     - `TotalValueWidget.swift`
   - (Or just paste their contents over the generated files.)

3. **App Group — add to BOTH targets**
   - Select the **Storedly** app target → Signing & Capabilities → **+ Capability** → App Groups
     → add `group.com.danielluo.Storedly`.
   - Select the **StoredlyWidget** target → same steps, same group. Point its entitlements file
     at `StoredlyWidget/StoredlyWidget.entitlements` (already in this folder) or let Xcode create one
     with the same group id.

4. **Build & run**
   - Run the app once so `WidgetDataWriter` publishes the current total.
   - Long-press the Home Screen → add the **Vault Total** widget.

## How data flows

- App: `WidgetDataWriter.update(total:count:)` writes to `UserDefaults(suiteName:)` and calls
  `WidgetCenter.shared.reloadAllTimelines()` (invoked from `HomeView` on appear / when the total changes).
- Widget: `SharedVault.snapshot()` reads the same App Group keys.

The App Group identifier (`group.com.danielluo.Storedly`) is referenced in:
- `Storedly/Services/WidgetDataWriter.swift` (app)
- `StoredlyWidget/TotalValueWidget.swift` (widget)

If you change it, update both.

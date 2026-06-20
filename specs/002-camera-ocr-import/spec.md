# Feature Specification: Camera & Barcode Import

**Feature Branch**: `002-camera-ocr-import`

**Created**: 2026-06-14

**Status**: Draft

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Point-and-Capture a Gift Card (Priority: P1)

A user holds a physical gift card up to the camera. The app scans the card in real time and extracts the merchant name, card number (full or last 4 digits), printed balance (if visible), and expiration date. The user reviews the pre-filled fields on a confirmation screen, edits anything wrong, and saves. The card immediately appears in the home screen vault stack.

**Why this priority**: This is the showpiece feature — the entire import flow delivers zero value without it. OCR extraction is the main differentiator over manual entry.

**Independent Test**: Launch the import camera, aim at any printed gift card, confirm fields are extracted and pre-filled, save, and verify the new card appears in the vault stack.

**Acceptance Scenarios**:

1. **Given** the vault is open, **When** the user taps the import button, **Then** the camera viewfinder opens with a live preview framed for a card.
2. **Given** the camera is aimed at a gift card, **When** text is detected, **Then** merchant name, card number, balance, and expiry fields are extracted and pre-filled on the review screen.
3. **Given** the review screen is shown with pre-filled fields, **When** the user corrects a field and taps Save, **Then** the card is saved with the corrected value and appears at the top of the vault stack.
4. **Given** the camera cannot read a field, **When** extraction fails for that field, **Then** that field is left blank and the user is prompted to fill it manually.

---

### User Story 2 — Scan and Store a Barcode or QR Code (Priority: P2)

During the same camera capture session, the app also detects any barcode or QR code printed on the card (Code128, Code39, QR, PDF417, Aztec). The symbology and raw value are stored alongside the card so the barcode can be regenerated and displayed at full brightness later when checking out at a cashier.

**Why this priority**: Many gift cards are redeemed by scanning the barcode, not reading the number. Without barcode capture the import is incomplete for a large portion of real-world cards.

**Independent Test**: Aim the camera at a card with a barcode or QR code. After saving, open the card detail and confirm the barcode is displayed scannable at full screen brightness.

**Acceptance Scenarios**:

1. **Given** a card has a barcode, **When** the camera captures it during import, **Then** the symbology (e.g., Code128) and raw value are saved to the card's barcode record.
2. **Given** a card has a QR code, **When** the camera captures it, **Then** the QR value and symbology are saved.
3. **Given** a card has both a barcode and a QR code, **When** the camera captures them, **Then** both are stored as separate barcode records on the card.
4. **Given** no barcode or QR is detected, **When** the user saves the card, **Then** the card is saved without a barcode record and no error is shown.
5. **Given** a stored barcode exists on a card, **When** the user opens the card's barcode view, **Then** the barcode is rendered full-screen at maximum display brightness for cashier scanning.

---

### User Story 3 — Manual Entry Fallback (Priority: P3)

When OCR cannot extract enough information (blurry image, worn card, foil printing), the user can dismiss the camera and enter card details manually. The same review/save screen used in the OCR flow is also reachable as a blank form.

**Why this priority**: OCR will not succeed on every card. A manual path ensures 100% of cards can be added regardless of condition.

**Independent Test**: Bypass the camera, open the manual entry form, fill all fields, save, and confirm the card appears in the vault.

**Acceptance Scenarios**:

1. **Given** the import camera is open, **When** the user taps "Enter Manually," **Then** a blank review form opens with all fields empty.
2. **Given** the blank form is shown, **When** the user fills in merchant name and card number then taps Save, **Then** the card is saved and appears in the vault stack.
3. **Given** OCR partially succeeds, **When** the review screen opens, **Then** successfully extracted fields are pre-filled and the user can fill remaining fields manually before saving.

---

### Edge Cases

- What happens when the camera permission is denied? → Show a permission prompt; if denied, surface a settings deep-link and fall back to manual entry.
- What happens when the card is reflective/foil and OCR reads nothing? → All fields remain blank on the review screen; user fills manually.
- What happens when multiple barcodes are detected (e.g., loyalty number + gift card number)? → All detected barcodes are stored; the user can select the primary one on the review screen.
- What happens when the extracted card number is ambiguous (partial digits)? → Pre-fill what was read; user corrects before saving.
- What happens if the user exits mid-capture without saving? → Nothing is saved; vault is unchanged.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The app MUST provide a camera import entry point from the home screen (the existing "+" button or a dedicated import button).
- **FR-002**: The camera view MUST display a live viewfinder with a card-shaped overlay guide.
- **FR-003**: The app MUST use on-device text recognition to extract: merchant name, card number (full or partial), printed balance (dollar amount), and expiration date from the live camera feed.
- **FR-004**: The app MUST detect and capture barcodes and QR codes (Code128, Code39, QR, PDF417, Aztec) in the same camera session as text OCR.
- **FR-005**: Each captured barcode MUST have its symbology type and raw string value stored in the existing Barcode entity linked to the card.
- **FR-006**: The app MUST present a review screen after capture with all extracted fields pre-filled and editable.
- **FR-007**: The user MUST be able to edit any pre-filled field before saving.
- **FR-008**: Tapping Save on the review screen MUST persist the card and navigate back to the home screen, where the new card appears in the vault stack.
- **FR-009**: The app MUST handle camera permission denial gracefully, offering a path to grant permission via device settings or fall back to manual entry.
- **FR-010**: A manual entry path MUST be accessible from the import camera screen, opening the same review form with all fields blank.
- **FR-011**: Stored barcode values MUST be renderable as a scannable barcode image at full display brightness from the card detail screen.
- **FR-012**: The import flow MUST work without an internet connection (all recognition is on-device).
- **FR-013**: Card number data captured via OCR MUST be encrypted before being saved, consistent with the encryption policy for all card numbers.

### Key Entities

- **Card**: The primary entity being created. Gains merchant, card number (encrypted), balance (as a BalanceEvent), and expiry from the import flow.
- **Merchant**: Looked up or created by name extracted from the card. Reuses existing Merchant model; no new entity needed.
- **Barcode**: Stores symbology type (Code128, Code39, QR, PDF417, Aztec, etc.) and raw string value. One card may have multiple Barcode records. Already exists in the data model.
- **BalanceEvent**: If a balance is printed on the card and extracted, a single BalanceEvent with the extracted amount is created as the initial balance.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user can import a standard gift card (name, number, barcode) in under 30 seconds from tapping the import button to seeing it in the vault.
- **SC-002**: OCR successfully pre-fills at least the merchant name and card number on 80% of standard printed gift cards in normal indoor lighting.
- **SC-003**: Barcode or QR codes present on the card are captured and stored in 95% of attempts under normal lighting.
- **SC-004**: A stored barcode renders as a scannable image that a standard retail barcode scanner can read successfully.
- **SC-005**: Manual entry allows a card to be added with zero OCR involvement, completing in under 60 seconds.
- **SC-006**: The import flow handles camera permission denial without crashing and presents a clear recovery path.

## Assumptions

- Camera access uses the device's rear camera only; front camera is not used for card scanning.
- OCR and barcode detection run entirely on-device; no image data is sent to any server.
- The existing Barcode model (symbology enum + value string) is sufficient to cover all required symbologies; no schema change is needed.
- When multiple barcode candidates are detected, all are saved; the first detected barcode is treated as the primary for display.
- Merchant name matching to existing Merchant records uses a case-insensitive exact match; no fuzzy matching or autocomplete is in scope for this stage.
- Balance extraction is opportunistic — many gift cards do not print the remaining balance, and absence of a balance field is expected and not an error.
- The "full-brightness barcode display" feature means the app sets screen brightness to maximum while the barcode is visible and restores it when the user navigates away.
- Card image capture (photo of the physical card for ImageAsset) is out of scope for this stage and will be addressed in a future iteration.

# Family Grocery Planner — Project Rules & Guidelines

## 1. Language & Localization (Mandatory)
- It is strictly forbidden to hardcode any user-facing text strings in the application (including UI elements, buttons, error messages, alerts, and placeholders).
- ALL text must be extracted into separate language/locale files (e.g., ARB files). Inside the code, you must exclusively use translation keys and the project's designated i18n functions or hooks (e.g., `context.l10n.someKey`).
- This is mandatory to ensure that the application supports dynamic locale switching and updates all text automatically when the user changes the selected language.

## 2. Barcodes and Product Catalogs (Mandatory)
- It is strictly forbidden to hardcode barcodes or static product catalogs in the application source code.
- All barcode lookups and product resolutions must be performed dynamically via external APIs (Walmart API, Kroger API, Open Food Facts) or dynamically saved in Firestore and runtime cache. Never embed barcode dictionaries, lists of sample barcodes, or static product mock catalogs in the project code.
- The barcode scanning functionality must strictly support only camera scanning or manual barcode input; no search by product name must ever be performed within the barcode lookup flow.

## 3. Notion Design Aesthetics (Mandatory)
All new and modified UI components, screens, dialogs, inputs, and visual elements in the project must strictly follow the Notion-inspired design system:
1. **Minimalist & Clean Canvas**: Zero heavy shadows, zero aggressive Material elevation/blobs, and no distracting ripple splashes (`splashColor: Colors.transparent`, `highlightColor: subtle`).
2. **Flat Hierarchy & Subtle Borders**: Elements use flat or semi-flat backgrounds with crisp 1px borders (`AppColors.outlineVariant`) instead of thick cards or heavy colored containers.
3. **Corner Radii**: Strict, moderate corner radii (4px for checkboxes, 8–10px for buttons, chips, and pills, 10–14px for dialogs/popovers). Avoid bubbly or exaggerated rounded corners.
4. **Input Fields**: Form inputs, titles, item names, and notes must be clean and unboxed—no grey rectangular container slabs, no heavy outlined boxes. Use transparent backgrounds with subtle underline or borderless styling and concise placeholder hints.
5. **Popovers & Floating Dialogs**: Prefer compact Notion-style popover cards with thin borders and subtle shadows (`showGeneralDialog`) over heavy full-screen bottom sheets whenever possible.
6. **Checkboxes**: Always use square Notion-style checkboxes (16–18px, 4px corner radius, thin outline when unchecked, solid accent with white checkmark when checked).
7. **Color Discipline**: Maintain a muted, document-like palette (`AppColors.background`, `AppColors.surface`, `AppColors.textPrimary`, `AppColors.textSecondary`) with accents used purposefully and sparingly (status pills, tags, primary action buttons).

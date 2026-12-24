# App icon

The chosen icon is **B3**: scattered pieces on a darker "before" half become a neat stack on a lighter "after" half, on Room Reset green. It echoes the app's before/after photos.

Why: in December 2026 the top cleaning and declutter apps on the App Store use houses, hearts, sparkles, brooms, spray bottles, bubbles and mascots, mostly in light blue or pastels. A deep green with a messy-to-tidy shape stands apart. It follows Apple's app icon guidance: one simple idea, bold filled shapes, no text, and no hand-drawn shine (iOS adds Liquid Glass).

To re-render: `swift IconConcepts.swift` (writes PNGs to /tmp/iconwork). The app uses an opaque 1024 × 1024 PNG in `MyApp/Assets.xcassets/AppIcon.appiconset`, so no alpha channel is allowed. A layered Icon Composer file could be made later from the same shapes.

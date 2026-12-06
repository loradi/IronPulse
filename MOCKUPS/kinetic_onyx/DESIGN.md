---
name: Kinetic Onyx
colors:
  surface: '#121317'
  surface-dim: '#121317'
  surface-bright: '#38393d'
  surface-container-lowest: '#0d0e12'
  surface-container-low: '#1a1b1f'
  surface-container: '#1e1f23'
  surface-container-high: '#292a2e'
  surface-container-highest: '#343539'
  on-surface: '#e3e2e7'
  on-surface-variant: '#c5c9ac'
  inverse-surface: '#e3e2e7'
  inverse-on-surface: '#2f3034'
  outline: '#8f9378'
  outline-variant: '#444932'
  surface-tint: '#b0d500'
  primary: '#ffffff'
  on-primary: '#2a3400'
  primary-container: '#caf300'
  on-primary-container: '#596c00'
  inverse-primary: '#536600'
  secondary: '#c8c6c5'
  on-secondary: '#313030'
  secondary-container: '#474746'
  on-secondary-container: '#b7b5b4'
  tertiary: '#ffffff'
  on-tertiary: '#303030'
  tertiary-container: '#e5e2e1'
  on-tertiary-container: '#656464'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#caf300'
  primary-fixed-dim: '#b0d500'
  on-primary-fixed: '#171e00'
  on-primary-fixed-variant: '#3e4c00'
  secondary-fixed: '#e5e2e1'
  secondary-fixed-dim: '#c8c6c5'
  on-secondary-fixed: '#1c1b1b'
  on-secondary-fixed-variant: '#474746'
  tertiary-fixed: '#e5e2e1'
  tertiary-fixed-dim: '#c8c6c5'
  on-tertiary-fixed: '#1b1c1c'
  on-tertiary-fixed-variant: '#474746'
  background: '#121317'
  on-background: '#e3e2e7'
  surface-variant: '#343539'
typography:
  display-lg:
    fontFamily: Inter
    fontSize: 48px
    fontWeight: '800'
    lineHeight: '1.1'
    letterSpacing: -0.04em
  headline-lg:
    fontFamily: Inter
    fontSize: 32px
    fontWeight: '700'
    lineHeight: '1.2'
    letterSpacing: -0.02em
  headline-lg-mobile:
    fontFamily: Inter
    fontSize: 28px
    fontWeight: '700'
    lineHeight: '1.2'
  headline-md:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '700'
    lineHeight: '1.3'
  body-lg:
    fontFamily: Inter
    fontSize: 18px
    fontWeight: '400'
    lineHeight: '1.5'
  body-md:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: '1.5'
  label-caps:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '700'
    lineHeight: '1.0'
    letterSpacing: 0.08em
  data-mono:
    fontFamily: JetBrains Mono
    fontSize: 14px
    fontWeight: '500'
    lineHeight: '1.0'
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  base: 4px
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
  gutter: 16px
  margin-mobile: 16px
  margin-desktop: 32px
---

## Brand & Style

This design system is engineered for high-performance athletes and bodybuilders who demand precision and intensity. The aesthetic is rooted in **Modern Minimalism with a High-Contrast edge**, specifically optimized for OLED displays through a "True Black" foundation. 

The brand personality is authoritative yet motivating—it doesn't just track data; it drives progress. The interface utilizes depth through tonal layering rather than traditional shadows, creating a focused environment that eliminates distractions and highlights critical performance metrics. The emotional response should be one of "readiness" and "power," echoing the atmosphere of a professional strength-training facility.

## Colors

The palette is dominated by **Pitch Black (#000000)** to provide infinite contrast for the **Electric Lime (#D4FF00)** accent. This primary color is reserved strictly for interactive elements, progress indicators, and "PR" (Personal Record) celebrations.

*   **Primary:** #D4FF00 — High energy, used for primary actions and achievements.
*   **Surface:** #121212 — Deep charcoal used for cards to separate content from the true black background.
*   **Stroke:** #222222 — Used for subtle borders on surfaces to define structure without adding visual noise.
*   **Typography:** White (#FFFFFF) for maximum legibility, with Silver (#8E8E93) for secondary metadata.

## Typography

The typography system leverages **Inter** for its neutral, highly legible characteristics at small sizes and its aggressive, powerful look when set in heavy weights. 

**Heading Strategy:** Headings should be set with tight letter-spacing and heavy weights (700+) to evoke a sense of strength. 
**Data Display:** **JetBrains Mono** is introduced for numerical data (reps, sets, timers, and weights) to ensure tabular alignment and a technical, precision-engineered feel.
**Accessibility:** Maintain high contrast ratios for all body text. Secondary information should never drop below a medium gray (#8E8E93).

## Layout & Spacing

The layout follows a **Fluid Grid** model optimized for the iOS form factor. We utilize an 8pt grid system to ensure consistent vertical rhythm.

*   **Margins:** Standardized 16px horizontal margins for mobile to maximize screen real estate for data.
*   **Padding:** Interactive elements like list items and cards use 16px internal padding (md).
*   **Safe Areas:** Strict adherence to iOS safe areas, particularly for the bottom tab bar and top navigation headers.
*   **Reflow:** On wider displays (iPad), content cards should span a maximum width of 600px or transition to a multi-column grid to maintain readability.

## Elevation & Depth

This design system avoids traditional drop shadows to maintain a clean, "digital-first" aesthetic. Depth is communicated through:

1.  **Z-Axis Layering:** The background is #000000. Interactive cards are #121212. Overlays or modals are #1A1A1A.
2.  **Strokes:** Surfaces are defined by a 1px solid border (#222222). This "ghost border" technique provides clarity on dark displays without the blurriness of shadows.
3.  **Active State:** When a card is pressed, the border color should shift to the Primary Accent (#D4FF00) or increase in brightness.

## Shapes

The shape language is **Rounded**, balancing the aggressive typography with a modern app feel. 

*   **Cards & Containers:** Use 1rem (16px) corner radius for a substantial, sturdy appearance.
*   **Buttons:** Primary action buttons should use the "Rounded-LG" (1rem) or Pill-shape for distinctiveness.
*   **Small Elements:** Chips and badges use Pill-shaping (full rounding) to contrast against the structural cards.

## Components

### Buttons
- **Primary:** Background #D4FF00, Text #000000. Bold weight. High-contrast.
- **Secondary:** Border #222222, Background transparent, Text #FFFFFF.
- **Ghost:** Text #D4FF00, no background. Used for secondary navigation actions.

### Activity Cards
- Background: #121212.
- Border: 1px solid #222222.
- Layout: Large display-weight numbers for primary metrics (e.g., Weight lifted), with mono-spaced labels for metadata.

### Progress Indicators
- **Rings:** Use #D4FF00 for the progress track and #1A1A1A for the empty track. Use rounded stroke caps.
- **Bar Charts:** Vertical bars with #D4FF00 fill. Use subtle #222222 horizontal grid lines for scale.

### Input Fields
- Background: #121212.
- Active State: Border shifts to #D4FF00.
- Labels: Small-caps above the field in #8E8E93.

### Navigation
- **Tab Bar:** Pure black background with a 0.5px #222222 top border. Icons in #8E8E93 (inactive) and #D4FF00 (active).
- **Headers:** Large, bold titles left-aligned in the navigation bar.
# Nosia design system — "Sauge Atelier"

Nosia is a self-hosted AI workspace for small teams, associations and freelancers: chat with your documents, keep notes, manage sources. The interface must feel **clear, calm and trustworthy every day**, with the warmth of the nosia.ai brand: sage greens, Raleway titles, plain language. Nosia's own "thinking" (suggestions, live states) is the only thing allowed to glow.

| Source of truth | Path |
| --- | --- |
| Colour and font tokens (Tailwind `@theme`) | `app/assets/tailwind/application.css` |
| Motion, radius, depth tokens, base typography, Raleway `@font-face` | `app/assets/stylesheets/nosia/design_system.css` |
| Shared component layer (surfaces, buttons, presses) | `app/assets/stylesheets/nosia/design_system_components.css` |
| Orbite app frame (rail, canvas) | `app/assets/stylesheets/nosia/orbite_shell.css` |
| Notes identity tokens (`--nx-*`) | `app/assets/stylesheets/nosia/notes_identity.css` |
| Fonts (self-hosted, SIL OFL) | `app/assets/fonts/brand/` (Raleway), `app/assets/fonts/notes/` (Inter, Space Grotesk, JetBrains Mono) |
| Icons | `app/assets/images/svg/*.svg` through `inline_svg` |
| Living style guide (local only) | `/design` — `app/views/design_system/show.html.erb`, data in `DesignSystemHelper`, behaviour in `design_specimen_controller.js`, layout in `design_style_guide.css` |

Before building a screen, open `/design` (signed in, `bin/dev`), reuse what is there and copy its markup. If a pattern is missing, add it to the stylesheet, to `/design` and to this file in the same change.

## 1. Principles

1. **Work first.** The composer, the note and the current list are always visible without hovering; controls appear on hover or selection only when they are secondary.
2. **Quiet surfaces, one loud action.** Sage neutrals everywhere; deep pine (light) or mint (dark) marks the primary action. One primary button per screen.
3. **Green is a signal, not a decoration.** Signal green `#1fcf5d` means "Nosia is thinking or suggesting" (rail dot, live indicator, suggestions). Never a background.
4. **Motion confirms, it never decorates.** Presses answer on the same frame; everything settles in under 450 ms.
5. **Never:** gradient glows, emoji as icons, pure black shadows, heavy borders around every box, more than one action green.

## 2. Foundations

### Colour

Tailwind's `neutral` and `green` palettes are remapped, so existing utilities (`bg-neutral-50`, `text-green-800`, `dark:bg-neutral-800`…) all speak the charter. In dark mode `.dark` redefines the dark steps to the nosia.ai palette.

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| Frame (`--orbite-shell`) | `#eef1eb` | `#131815` | App background around the canvas |
| Paper (`--orbite-paper`, `neutral-50`/`white`) | `#fcfdf9` | `#171c19` | Page canvas |
| Surface (`white` / `neutral-800`) | `#ffffff` | `#222923` | Cards, panels |
| Soft (`neutral-100` / `neutral-700`) | `#eef1eb` | `#2b332b` | Hover, selected rows, chips |
| Ink (`--orbite-text`) | `#26332a` | `#f1f3ed` | Text |
| Muted text (`neutral-500` / `--orbite-muted`) | `#66735f` (4.9:1) | `#bdc5bb` | Secondary text |
| Action (`green-700` / `green-300`) | `#335940` | `#86efac` | Primary buttons, links, focus |
| On action | `#ffffff` | `#052e16` | Text on primary buttons |
| Signal (`--color-signal`) | `#1fcf5d` | `#1fcf5d` | Nosia thinking / live only |
| Hairline (`--ds-hairline`) | ink 10 % | ink 10 % | Surface edges |

Text contrast ≥ 4.5:1; control boundaries ≥ 3:1.

### Typography

| Role | Family | Notes |
| --- | --- | --- |
| Titles (`h1`, `h2`, `.n-title`, page titles) | Raleway (`--font-display`) | 700, tracking −0.025em, `text-wrap: balance` — the nosia.ai voice |
| UI and body | Inter (`--font-sans`) | 400–600; crisp at 12–15 px, tabular figures for numbers |
| Small labels (dates, shortcuts, tags) | JetBrains Mono (`--font-mono`) | 11–12 px |

Page title step: `clamp(1.5rem, 1.25rem + .8vw, 1.875rem)`, line-height 1.15.

### Space, shape, elevation

- 4 px grid. Radii are concentric: `--ds-radius-sm` 8 px (controls), `--ds-radius-md` 12 px (cards), `--ds-radius-lg` 20 px (canvas, dialogs).
- Surfaces use a hairline border plus `--ds-elevation-1`; hover lifts to `--ds-elevation-2`. Rings-only surfaces use `--ds-shadow-1/2/3`. Shadows are sage-tinted, never pure black in light mode.

### Motion

Physical and quick: things respond on the same frame, settle with a spring, never bounce on large surfaces.

| Token | Value | Use |
| --- | --- | --- |
| `--ds-duration-instant` … `--ds-duration-slower` | 80 / 150 / 220 / 320 / 480 ms | press / hover / popover / dialog / page |
| `--ds-ease-standard`, `--ds-ease-out`, `--ds-ease-out-expo`, `--ds-ease-in` | cubic-bezier | colour, enter, reveal, exit |
| `--ds-spring-snappy` / `-smooth` / `-pop` | `linear()` springs, 300 / 460 / 560 ms | release, dialog, success |

| Use | Duration | Curve | Transform |
| --- | --- | --- | --- |
| Press | instant | ease-standard | `scale(.97)` (cards `.985`) |
| Release | spring-snappy | spring-snappy | back to 1 |
| Hover colour / shadow | fast | ease-standard | — |
| Card hover lift | base | ease-out | `translateY(-2px)` + elevation-2 |
| Page change (Notes) | slower | ease-out-expo | View Transition; sidebar and header stay |

Rules: transform and opacity only; `prefers-reduced-motion` collapses durations to 1 ms and removes lifts and presses.

### Micro-interactions

- Buttons (`.n-workspace-button`, `.n-btn*`, `.n-notes-button`, `.n-orbite-control`): press → `scale(.97)` instantly → spring back.
- Interactive cards (`.n-settings-card`, `.n-dashboard-shortcut`, `a.n-card`, `a.n-account-source`): hover lift 2 px; press settles to `.985`.
- Notes rail entry: active page marked by a Signal dot.

### Signature moments

1. **Nosia thinking** — `.ds-thinking.is-thinking`: a slow Signal-green orbit runs around the composer while an answer is prepared; a static green edge with reduced motion. Specimen ready in `/design`; wiring it to the real chat composer is the next step.
2. **Saved** — `.ds-toast`: rises on a snappy spring; the check pops (`spring-pop`) and draws itself (300 ms).

## 3. Components

| Component | Class | Notes |
| --- | --- | --- |
| Primary button | `.n-workspace-button.n-workspace-primary`, `.n-btn-primary` | Action green, inset highlight, one per screen |
| Secondary button | `.n-workspace-button` | Surface + strong border (3:1) |
| Panel | `.n-workspace-panel`, `.n-dashboard-panel`, `.n-account-panel`, `.n-profile-card` | Hairline + elevation-1 |
| Interactive card | `.n-settings-card`, `.n-dashboard-shortcut`, `a.n-card` | Lift on hover |
| Rows | `.n-mcp-row`, `.n-settings-tool-row`, `.n-skills-rows` | Hairline + elevation-1 |

| Field | `.ds-input` | Soft well, action-green focus ring, one shake on error (`aria-invalid`) |
| Dialog | `dialog.ds-dialog` | Smooth-spring entry, faster exit, blurred sage scrim |
| Toast | `.ds-toast` in `.ds-toasts` | Snappy-spring rise, drawn check |

New surfaces join the selector lists in `design_system_components.css` instead of adding their own border colour.

## 4. Content rules

- Every user-facing string lives in the locale files (en and fr); `test/internationalization/view_copy_test.rb` fails on literals.
- Sample data is synthetic.

## 5. Accessibility checklist

- Text contrast ≥ 4.5:1, control boundaries ≥ 3:1, visible focus everywhere.
- Touch targets ≥ 44 px on primary mobile actions.
- Real elements: `<button>`, `<a href>`, `<label>`, `<dialog>`, `<nav>`.

## 6. Adding or changing a component

1. Compose from existing classes and tokens; a missing value becomes a token with a reason.
2. Give it every state (hover, pressed, focus, disabled, loading, error, empty) and phone layout (no horizontal scroll at 375 px).
3. Use only motion tokens; no `transition: all`, no animated layout properties.
4. Document it here in the same change.
5. Add a specimen with every state to `/design`.
6. Run `bin/rails test test/controllers/design_system_controller_test.rb test/system/design_system_test.rb test/internationalization` and the browser tests of the screen.

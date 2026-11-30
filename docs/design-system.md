# Nosia design system — "Sauge Atelier"

Nosia is a self-hosted AI workspace for small teams, associations and freelancers: chat with your documents, keep notes, manage sources. The interface must feel **clear, calm and trustworthy every day**, with the warmth of the nosia.ai brand: sage greens, Raleway titles, plain language. Nosia's own "thinking" (suggestions, live states) is the only thing allowed to glow.

| Source of truth | Path |
| --- | --- |
| Colour and font tokens (Tailwind `@theme`) | `app/assets/tailwind/application.css` |
| Motion, radius, depth tokens, base typography, Raleway `@font-face` | `app/assets/stylesheets/nosia/design_system.css` |
| Shared component layer (surfaces, buttons, presses) | `app/assets/stylesheets/nosia/design_system_components.css` |
| Component library (`ds-` buttons, forms, navigation, data, feedback, popups, editorial) | `app/assets/stylesheets/nosia/design_system_library.css` |
| Conversation components (messages, answers, composer, usage, history) | `app/assets/stylesheets/nosia/design_system_chat.css` |
| Page structure (frame, page header, panels, card grids, navigation cards, list rows) | `app/assets/stylesheets/nosia/design_system_layout.css` |
| Content (charts, file drop, secrets and code, trees and pickers, sign-in) | `app/assets/stylesheets/nosia/design_system_content.css` |
| Orbite app frame (rail, canvas) | `app/assets/stylesheets/nosia/orbite_shell.css` |
| Notes identity tokens (`--nx-*`) | `app/assets/stylesheets/nosia/notes_identity.css` |
| Fonts (self-hosted, SIL OFL) | `app/assets/fonts/brand/` (Raleway), `app/assets/fonts/notes/` (Inter, Space Grotesk, JetBrains Mono) |
| Icons | `app/assets/images/svg/*.svg` through `icon(name)` |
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
| Frame (`--ds-frame`), raised surface (`--ds-surface-raised`, hover `--ds-surface-hover`) | `#eef1eb`, white, `neutral-50` | `#131815`, `neutral-800`, `neutral-900` | App background; panels and cards; their hover. Orbite's `--orbite-*` variables are aliases of these |
| Component surfaces (`--ds-surface`, `--ds-surface-sunken`, `--ds-text`, `--ds-text-muted`, `--ds-line`, `--ds-control`, `--ds-accent`, `--ds-accent-alt`, `--ds-on-accent`) | Orbite values | Orbite values | What `ds-` components paint with, so they look the same inside and outside the app frame |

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
| Page change (every visit) | fast out / slow in | ease-in / ease-out-expo | View Transition: the page fades out, the next one rises 6 px; rail, mobile top bar and tab bar stay. Back = plain fade, refresh/morph = none |
| Route progress | shown after 250 ms | Turbo | `.turbo-progress-bar`, 2 px, action green (`--ds-accent`) |
| Pending submit | shown after 150 ms | spin | `.ds-btn[aria-busy]` spinner on the submitter (set by `application.js`); `data-turbo-submits-with` keeps its own label |
| Frame loading | base, after fast | ease-standard | `turbo-frame[busy]` dims to .55 |
| List entrance | slow, +35 ms per item (`--ds-stagger-step`, max 12 steps) | ease-out | `.ds-stagger` on a list: items rise 6 px one after another, only while the page arrives (`html:not([data-settled])`); live updates and morphs appear in place |

Rules: transform and opacity only; `prefers-reduced-motion` collapses durations to 1 ms, removes lifts and presses and turns page transitions off. Navigation motion lives in `nosia/motion.css`; `/design#design-motion` shows the page curve and the progress bar.

### Micro-interactions

- Buttons (`.n-workspace-button`, `.n-btn*`, `.n-notes-button`, `.n-orbite-control`): press → `scale(.97)` instantly → spring back.
- Interactive cards (`.n-settings-card`, `.n-dashboard-shortcut`, `a.n-card`, `a.n-account-source`): hover lift 2 px; press settles to `.985`.
- Rail entries: the active section is marked by `aria-current` (whole section, e.g. any Notes or Sources page), never by Signal green.

### Signature moments

1. **Nosia thinking** — `.ds-thinking` adds a Signal-green orbit to the composer during live generation. Reduced motion keeps a static green edge. `/design` uses `.is-thinking` to replay the same feedback.
2. **Saved** — `.ds-toast`: rises on a snappy spring; the check pops (`spring-pop`) and draws itself (300 ms).

## 3. Components

The component library lives in `design_system_library.css` (prefixed `ds-` so it never collides with the per-screen `n-*` classes or Tailwind). `/design` shows every one with its states. Older screens still use their `n-*` classes; migrate them screen by screen (the conformance baseline tracks progress).

### Actions
| Component | Markup | Notes |
| --- | --- | --- |
| Button | `.ds-btn` + `.ds-btn-primary` / `-secondary` / `-ghost` / `-danger` | One primary per screen; sizes `.ds-btn-sm` / `.ds-btn-lg`, `.ds-btn-block`, icon-only `.ds-btn-icon` + `aria-label`; busy with `aria-busy="true"` (spinner, width kept); press scale on a snappy spring |
| Link | `.ds-link`, `.ds-link-more` (arrow nudges on hover) | |
| Legacy buttons | `.n-workspace-button(.n-workspace-primary)`, `.n-btn-primary` | Restyled by `design_system_components.css`; prefer `.ds-btn` in new code |

### Forms — use `DesignSystemFormBuilder`
```erb
<%= form_with model: @record do |f| %>
  <%= f.field :title, hint: t(".title_hint") %>
  <%= f.field :kind, as: :select, choices: @kinds %>
  <%= f.field :notes, as: :text_area, optional: true %>
  <%= f.switch :enabled, t(".enabled") %>
  <%= f.submit t(".save") %>
<% end %>
```
Renders `.ds-field` > `.ds-label` (+ `.ds-label-optional`) + `.ds-input` / `.ds-textarea` / `.ds-select` + `.ds-hint` + `.ds-field-error` (icon + message). Errors set `aria-invalid` and `aria-describedby`; Rails' `field_with_errors` wrapper is off (`config/initializers/field_error_proc.rb`). Select: `.ds-select` (always added by the builder, even next to a screen class), `.ds-select-sm` (32 px) and `.ds-select-quiet` (no border until hover) for toolbars and the composer; a custom chevron, and where `appearance: base-select` is supported a raised list (`::picker(select)`) with hover rows, an accent check (`option::checkmark`), a rotating `::picker-icon` and a spring opening, all off under reduced motion. Where the browser cannot style the list, `ds_select_controller.js` (`data-controller="ds-select"`, added by the builder; add it by hand on `select_tag`) hides the native select and draws the same list: `.ds-select-trigger` button, `.ds-select-list` popover, `.ds-select-option` rows, with arrows, Home/End, type-ahead, Enter, Escape, and a `change` event on the real select. Never style a select by hand, add a second chevron or let the browser's list show. Choices: `.ds-choice` with `.ds-checkbox`, `.ds-radio`, `.ds-switch` (`role="switch"`). Search: `.ds-search` + `icon("search")` + `.ds-kbd`. `ApplicationController` uses the builder by default. Existing controls can supply their layout classes, and an explicitly styled submit keeps Rails’ submit-input markup.

### Navigation
`.ds-breadcrumb` (`aria-current="page"` on the last item), `.ds-tabs` > `.ds-tab[role=tab][aria-selected]` (underline slides on a spring), `.ds-segmented` > `button[aria-pressed]`, `.ds-pagination` (`aria-current` on the page).

### Status vocabulary — `status_badge(object, status)`
| Object | Statuses (tone) |
| --- | --- |
| `:source` | pending (info), indexed (success), failed (danger + icon) |
| `:note_index` | empty, pending (info), ready (success), failed (danger + icon) |
| `:mcp_server` | disabled, disconnected (warning), connecting (info), ready (success), error (danger + icon) |
| `:skill_run` | pending (info), completed (success), failed (danger + icon), timed_out (warning) |
| `:note_import` | uploading, sealed, queued (info), running (live — Signal dot), succeeded (success), failed (danger + icon), expired |

Words live in `statuses.<object>.<status>` (en and fr). An unknown status raises `ArgumentError`: add it to `StatusHelper::STATUSES`, the locales and this table in the same change.

### Data
`.ds-stat` (`.ds-stat-label`, `.ds-stat-value` in Raleway with tabular figures, `.ds-stat-trend`), `.ds-table-wrap` > `.ds-table` (`th[aria-sort]` + `.ds-sort`, `tr[aria-selected]`, `.ds-num`), `.ds-kv` description list, `.ds-timeline` + `.ds-avatar`.

### Feedback
`.ds-alert` + `-info` / `-success` / `-warning` / `-danger` (icon, `.ds-alert-title`, text; `role="alert"` for danger), `.ds-spinner`, `.ds-progress` (`--value` 0–1), `.ds-skeleton` (+ `-title`, `-line-short`, inside `turbo-frame[aria-busy]`), `.ds-empty` (icon, `.ds-empty-title`, sentence, one action), `[data-ds-tooltip]`, toasts `.ds-toast`.

### Popups
| Popup | Use | Markup |
| --- | --- | --- |
| Menu | A few actions on one object | `button[popovertarget]` + `.ds-menu[popover][role=menu]` > `.ds-menu-item` (`-danger`), `.ds-menu-separator` |
| Dialog | A blocking decision or a short form | `dialog.ds-dialog` opened with `showModal()`; centred, smooth spring |
| Side sheet | Details or filters next to the content | `dialog.ds-sheet` |
| Toast | Confirm something that already happened | `.ds-toast` in an `aria-live` `.ds-toasts` region |

### Editorial
`.ds-prose` for chat answers, note previews and help pages (headings in Raleway, lists, quotes, code, tables); `.ds-citation` for numbered source links.

### Structure (`/design#design-layout`, `/design#design-frame`)
Every screen is built from these. Screens keep their `n-*` classes as hooks and set only their own columns.

| Component | Markup | Notes |
| --- | --- | --- |
| Page header | `workspaces/_header` renders `.ds-page-header` > `.ds-page-heading-row` > `.ds-page-heading` (`h1.ds-page-title`, `.ds-page-context` with `.ds-page-scope`, `.ds-page-description`, `nav.ds-page-trail`) + `.ds-page-actions` | Use the partial; Raleway title, scope as a soft pill, trail with visible `/` separators |
| Panel | `.ds-panel` (+ `.ds-panel-flush`, `.ds-panel-sunken`), `.ds-panel-header`, `.ds-panel-title`, `.ds-panel-description` | Raised white surface, hairline, elevation 1; 1.25 → 1.5 rem padding from 40 rem |
| Card grid | `ul.ds-card-grid` | Auto-fill columns of at least 16 rem |
| Navigation card | `a.ds-navcard` > `.ds-navcard-icon`, `.ds-navcard-title`, `.ds-navcard-chevron`, `.ds-navcard-description`; `.ds-navcard-stacked` for compact tiles | Hover tints the surface (`--ds-surface-hover`) and nudges the chevron; the card never moves |
| List row | `.ds-rows` (in a `.ds-panel.ds-panel-flush`) > `.ds-row` > `.ds-row-identity` (`.ds-row-icon`, `.ds-row-main` with `.ds-row-title`, `.ds-row-detail`, `.ds-row-meta`) + `.ds-row-actions`; `.ds-row-top` aligns to the top | Columns come from `--ds-row-columns` and `--ds-row-columns-wide` (from 80 rem), padding from `--ds-row-padding`; one column under 40 rem. Destructive row action: `.ds-btn.ds-btn-ghost.ds-btn-danger-text` |
| Frame | `.ds-frame`, `.ds-rail-item` (icon links and controls, `aria-current="page"` tinted), `.ds-canvas`, `.ds-nav-panel` | The real frame is `application/_orbite_shell`; its rail items are `.ds-rail-item` |

Buttons are 44 px tall (`.ds-btn`, `.ds-btn-icon`) to keep touch targets; `.ds-btn-sm` (32 px) only where a larger target sits around it.

### Content (`/design#design-charts`, `#design-files`, `#design-secrets`, `#design-trees`, `#design-auth`)

| Component | Markup | Notes |
| --- | --- | --- |
| Sparkline | `svg.ds-sparkline[role=img]` with `polyline[pathLength="1"]` (+ optional `path.ds-sparkline-area`); `.ds-sparkline-compact` for 3 rem | Draws itself once; numbers always also in a table (`details.ds-disclosure`) |
| Bar | `.ds-bar > .ds-bar-fill[style="--value: 42%"]`, label row `.ds-bar-row` | Grows from the left; never an inline `width` |
| Drop zone | `label.ds-dropzone` (`.ds-dropzone-icon`, `-title`, `-hint`, hidden file input); `data-dragging` or `data-active="true"` while a file is over it; `.ds-drop-overlay` for a whole page | Dashed → solid accent |
| Upload list | `ul.ds-uploads > li.ds-upload[data-upload-status]` with `.ds-upload-mark`, `.ds-upload-name`, `.ds-upload-state`, `.ds-progress`, `.ds-upload-remove`; `.ds-upload-plain`, `.ds-upload-error` | The mark follows the status: ring, Signal spinner, drawn check, cross. Built by `dropzone_controller.js` |
| Secret | `.ds-secret` > `input.ds-secret-value[readonly]` + `button.ds-btn.ds-copy[data-copied]` with `.ds-copy-idle` / `.ds-copy-done` icons | `data-copied="true"` after a successful copy draws the check |
| Code | `.ds-code` (+ `.ds-code-header` with a `.ds-copy` button) `> pre` | Dark block in both themes; scrolls inside |
| Tree | `ul.ds-tree[role=tree]`, `.ds-tree-item` (`aria-current`), `button.ds-tree-toggle[aria-expanded]`, `.ds-tree-count` | Children indent on a hairline guide. Notes uses a native details disclosure for its branches. |
| Icon picker | `ul.ds-icon-grid > li > button.ds-icon-choice[aria-pressed]` | Pops on press |
| Sign-in | `application/_auth` renders `.ds-auth-layout` with a brand panel and a form of `.ds-field` controls | The public entry, first-run screen and catalogue share the layout. Mobile shows the form and the language and theme controls. |

### Conversation (`/design#design-chat`)
The chat screens use only these. The `n-chat-*` / `n-composer-*` classes stay on the markup as hooks for Stimulus and tests; they carry layout only, never colour, radius or motion.

| Component | Markup | Notes |
| --- | --- | --- |
| Message | `.ds-message` (+ `.ds-message-user`), `.ds-bubble` (user), `.ds-message-role` + `.ds-message-body` (assistant) | Error: `.ds-message-body[data-chat-error=true]` with `role="alert"` and a retry `.ds-btn-primary` in `.ds-message-actions` |
| Answer text | `.ds-prose.ds-prose-fill` | Markdown answers: headings, lists, inline `code`, `pre` blocks, tables wrapped in `.table-wrapper` (sticky header, scroll inside the answer), `kbd`, `hr` |
| Disclosure | `details.ds-disclosure > summary` | Sources, reasoning, response details, methodology; chevron turns, content rises in |
| Sources | `ol.ds-sources > li > a.ds-source` with `.ds-source-index`, `.ds-source-title`, `.ds-source-meta` | Numbered like the inline `.ds-citation` markers |
| Progress | `.ds-phase` (`.ds-phase-indicator`, `.ds-phase-copy`, `.ds-phase-title`, `.ds-phase-detail`) | Signal green, pulses; one step at a time from `nosia.chat.phases.*` |
| Tool calls | `.ds-tool-calls > code.ds-tool-call > .ds-tool-call-name` | Monospace chips |
| Usage | `dl.ds-values`, `.ds-meter` + `.ds-meter-segment(-alt)` with `style="--share: N"`, `.ds-meter-key(-alt)`, `.ds-inset` | Second series is dashed so it reads without colour; `data-empty="true"` for no usage |
| History | `.ds-palette-search` followed by `.ds-palette-results` with dated groups of `ul.ds-navlist > li > a.ds-navlist-item` | On large screens, the same arrow in the rail collapses and reopens the conversation column. Cmd+K / Ctrl+K focuses the column’s search or opens the palette when the column is closed. The navigation sheet carries history on phones. Search matches title and account. Arrow keys move through matches, Enter opens one, and Escape closes the dialog. |
| Composer | `.ds-composer` > `.ds-composer-surface` > editor or `.ds-composer-input`, `.ds-composer-errors`, `.ds-composer-actions` (`.ds-composer-control`, `.ds-composer-count`, `.ds-composer-send`, `.ds-composer-stop`); `.ds-composer-meta`, `.ds-composer-notice` | 44 px targets, press spring, focus ring on the whole surface |
| Composer menus | Tools: `.ds-composer-popover` with `.ds-menu-heading` and `label.ds-menu-check` + `input.ds-checkbox`; skills: `.ds-listbox[role=listbox] > .ds-option[role=option][aria-selected]` with `.ds-option-name` / `.ds-option-detail` | |

### Home dashboard (`dashboards/show`)
A command centre built from existing components; its screen classes live in `dashboard_home.css` (unlayered, like `composer.css`).

| Part | Markup | Notes |
| --- | --- | --- |
| Hero | `.n-dashboard-hero` > `.ds-page-scope`, `h1.n-dashboard-greeting`, `.n-dashboard-lede`, the chat composer (`chats/_form`), `ul.n-dashboard-suggestions > button.n-dashboard-suggestion` | Suggestions fill the composer through `prompt_suggestions_controller.js`; the send button stays the only primary action |
| Resume | `.n-dashboard-feature` (latest conversation), `.n-dashboard-rows > .n-dashboard-row`, notes as `.ds-navcard.ds-navcard-stacked` | Hover tints and nudges the arrow; cards never move |
| Pulse | `.ds-panel.n-dashboard-pulse` with `.ds-stat-label`, `.ds-stat-value`, `.ds-bar` per source status, `.ds-sparkline-compact` | Pending bars use sky, failed bars red, ready bars the accent |
| Entrance | `.n-dashboard-reveal` | Short rise in sequence; none under reduced motion |

### Density
Add `.density-compact` on a container to tighten buttons, fields, tables, stats and badges — never a second component set.

### Surfaces (legacy screens)
`.n-workspace-panel`, `.n-dashboard-panel`, `.n-account-panel`, `.n-profile-card`, `.n-settings-card`, `.n-dashboard-shortcut`, `a.n-card` and the MCP/skills/settings rows get the hairline + elevation treatment from `design_system_components.css`. New surfaces join that selector list instead of adding their own border colour.

### Signature components
`.ds-thinking.is-thinking` (orbit), `.ds-input` (soft well, error shake), `dialog.ds-dialog`, `.ds-toast` (drawn check).

### Error pages
`public/404.html`, `422.html`, `500.html`, `406-unsupported-browser.html`: self-contained (no external assets), token values inlined as custom properties, light and dark, bilingual en/fr, one action back to Nosia, a short rise with a reduced-motion fallback. Guarded by `test/packaging/bilingual_error_pages_test.rb`.

### E-mails
Out of scope: Nosia sends no e-mail today. When it does, add a table-based mailer layout with token values inlined, a text part, a preview linked from `/design`, and a mailer-layout test.

## 4. Content and data rules

| Need | Helper | Result |
| --- | --- | --- |
| Status | `status_badge(:source, :indexed)` | toned `.ds-badge` with translated words |
| Icon | `icon("search")`, `icon("trash-bin", label: t(".delete"))` | curated SVG, hidden unless labelled; unknown names raise |
| Date | `format_date(date, :short \| :long)` | `<time>` "26 nov." / "26 novembre 2026" |
| Relative time | `format_relative_time(time)` | `<time>` "il y a 3 min", long date after a week |

- Every user-facing string lives in the locale files (en and fr); `test/internationalization/view_copy_test.rb` fails on literals. Scripts read their words from data attributes or `<template>`s.
- Sample data in `/design` is synthetic (`DesignSystemController::SampleRequest`, `DesignSystemHelper`).

## 5. Accessibility checklist

- Text contrast ≥ 4.5:1, control boundaries ≥ 3:1, visible focus everywhere.
- Touch targets ≥ 44 px on primary mobile actions.
- Real elements: `<button>`, `<a href>`, `<label>`, `<dialog>`, `<nav>`.

## 6. Enforcement

`test/design_system/conformance_test.rb` scans every view (except `/design`), every stylesheet and every Stimulus controller and fails on: inline `style` (custom properties allowed), raw colours in views, arbitrary Tailwind colours, inline `<svg>`, inline event handlers, emoji, arbitrary Tailwind timings; in stylesheets raw colours outside a `--token` declaration, `transition: all`, raw durations and easing curves, animated layout properties; words in JavaScript; controllers without a usage comment; missing reduced-motion blocks. A justified technical exception carries `design-system: allow (reason)` on the same line.

The legacy baseline in `test/design_system/legacy.yml` is empty. Every new violation fails the check. Other guards: `test/controllers/design_system_controller_test.rb` (every section, variant, status and popup of `/design`), `test/system/design_system_test.rb` (interactions, centred dialog, no horizontal scroll at 375 px), `test/form_builders/design_system_form_builder_test.rb`, `test/helpers/status_helper_test.rb`, `test/packaging/bilingual_error_pages_test.rb`.

## 7. Adding or changing a component

1. Compose from existing classes and tokens; a missing value becomes a token with a reason.
2. Give it every state (hover, pressed, focus, disabled, loading, error, empty) and phone layout (no horizontal scroll at 375 px).
3. Use only motion tokens; no `transition: all`, no animated layout properties.
4. Document it here in the same change.
5. Add a specimen with every state to `/design`.
6. Run `bin/rails test test/design_system test/controllers/design_system_controller_test.rb test/form_builders test/helpers test/internationalization` and `bin/rails test test/system/design_system_test.rb` plus the browser tests of the screen.

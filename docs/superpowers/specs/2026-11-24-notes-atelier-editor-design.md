# Notes: Atelier editor and "Ink & Signal" identity

Date: 2026-11-24
Branch: `feat/notebook-ux` (from `feat/notebook`)
Builds on: `2026-11-21-notes-workspace-design.md` and the 2026-11-22 Notes specs. Everything they decide still holds unless this document says otherwise.

## Intent

Make note-taking the centre of Nosia: a "digital brain" that small teams (TPE/PME) and freelancers can use without training, as intuitive as Notion. Nosia's edge over Notion is that it already embeds every note. The editor should use that edge visibly: **while you write, Nosia shows what you already know about the subject.**

Reference users:
- **Sophie** runs an 8-person agency. She takes notes in client calls and team meetings and loses track of "where did we write that down?".
- **Karim** is a freelance developer. He takes quick notes between missions and needs to recall context fast before a client call.

This is the first of three stages the user agreed on: **(2) ideas connect** (this document, editor first), then **(1) effortless capture** (Today, Inbox/"À trier", suggestions), then **(3) "Brief me"** (synthesis pages). The global knowledge map comes right after this editor, as its own design.

## Goals

- A premium, Notion-like writing experience in the Notes workspace, in the new "Encre & Signal" (Ink & Signal) identity.
- Links between notes (`[[`), backlinks, and an **Atelier panel** that suggests related notes live while writing.
- Agency-grade visual quality ("design an agency would bill 30k€ for").

## Non-goals (this release)

- Re-skinning the rest of the app (chat, sources, settings, Orbite rail). The user chose Notes only; the rest follows later.
- Drag-to-reorder blocks (⋮⋮ handles). Lexxy has no native block drag; deferred.
- Global knowledge map, Today/daily note, Inbox ("À trier"), capture suggestions, "Brief me" pages.
- Replacing Lexxy, changing the body storage format, real-time co-editing, page covers.

## Anti-goals

- The panel must not feel like noise or surveillance: no flashing, no reshuffling while the user reads it, no suggestions for empty or trivial text.
- Green must never be decorative. If green appears, Nosia (AI, suggestion, live state) is speaking.
- No regression of existing Notes guarantees: autosave/conflict handling, account isolation, trash visibility rules, hashtag extraction, Markdown import, chat retrieval.

## Identity: Encre & Signal (scoped to Notes)

Chosen by the user over "Sauge" (Orbite evolution) and "Atlas" (cartography/serif) after comparing brand boards.

- **Wordmark:** lowercase `nosia.` set in Space Grotesk 600. The final dot is the symbol (a note, a node, a connected idea) and is the only coloured part of the logo, in signal green. Shown in the Notes sidebar header as `nosia. notes`. The global logo asset (`nosia-logo.png`) is not replaced in this release.
- **Palette (light):** Paper `#faf9f6` (page), Stone `#efece6` and `#f4f2ed` (sidebar, panel, chips), Lead `#8a857b` (secondary marks), Ink `#16150f` (text at ~92% / 62% / 40% opacity for primary/secondary/tertiary; primary buttons), hairlines in Ink at ~9% opacity, Signal `#1fcf5d` with a darker `#12a046` for text on light backgrounds and a 12% tint for backgrounds.
- **Palette (dark):** layered, never pure black: `#121210` base, `#1c1b18` surfaces, light ink `#ecebe6`, the same signal green. Reuse the existing light/dark switching mechanism.
- **Signal rule:** green is reserved for Nosia thinking for you: link suggestions, the live indicator, "✦ Ask"/"✦ Summarise" actions, the suggested edge on the mini-map. Primary buttons are ink; selection states are neutral.
- **Typography:** Space Grotesk (note titles, section headings, wordmark), Inter (all UI and body text, body 15–16px / ~1.65), JetBrains Mono (small labels: tags, dates, keyboard hints, save status). Self-host the fonts (privacy-first, self-hosted product: no Google Fonts requests at runtime).
- **Craft:** 4px spacing grid; radius 6–8px on controls, ~12px on cards; thin borders over boxes; controls appear on hover/selection; short motion (120–200ms) on menus and popovers only, no bouncing, respect `prefers-reduced-motion`.
- **Scope mechanism:** define the identity as CSS custom properties under the Notes workspace root (`.n-notes` or a dedicated identity class), so nothing outside Notes changes. The Orbite rail keeps its current look and sits next to the Notes workspace.

## Editor: layout "Atelier" (B)

Chosen over "Papier" (page only, backlinks at the foot) and "Focus" (no sidebar, margin annotations). The user's choice includes the full A editor feature set.

```
┌rail┬ sidebar ───────┬ page ─────────────────────────┬ Atelier panel ───────┐
│ 💬 │ nosia. notes   │ Clients / Dupont   ✓ saved ··· │ You already wrote    │
│ 📚 │ [Search… ⌘K]   │ 📞                             │ about this  ● LIVE   │
│ ✎  │ [+ New note]   │ Appel Dupont                   │ ┌ Relance paiement ┐ │
│ ⚙  │ Folders        │ #client                        │ │ « acompte 30 %…» │ │
│    │ ▾ Clients      │ Validation de la ◆Refonte v2…  │ │        + Link    │ │
│    │   📞 Appel…    │ ## Next steps                  │ └──────────────────┘ │
│    │   📄 Devis v1  │ ☐ Send the ◆Devis v1           │ Mentioned in · 2     │
│    │ Tags           │ ☐ …                            │ Around this note     │
│    │ Trash          │                                │ (local mini-map)     │
└────┴────────────────┴────────────────────────────────┴──────────────────────┘
```

Mockups: `.superpowers/brainstorm/…/content/editeur-v2.html` (option B) and `identite.html` (option B), kept in the session scratchpad.

### Page

- **Page icon:** an optional emoji above the title, set via a small picker; stored on the note (new column). Shown in the sidebar tree, lists, link pickers, backlinks, panel cards and the mini-map, falling back to a neutral note glyph. Chat citations are **not** changed (chat is out of scope). *(Claude's call, from "don't touch the rest".)*
- **Title:** the existing optional title, rendered large (Space Grotesk ~34px); Enter in the title moves focus into the body.
- **Meta line:** last editor/time and the note's hashtags as mono chips.
- **Body column:** centred, ~580px max (narrower when the panel is open), generous line height.
- **Save status:** discreet mono text in the top bar (`✓ saved`, `saving…`, error/conflict states from the existing autosave), plus the existing actions menu (Move, Pin, Trash).

### Writing (Notion-like, built on Lexxy)

- **Slash menu (`/`):** a Lexxy prompt with plain-language items, each with an icon and one-line hint: Heading, Subheading, To-do list, Bulleted list, Numbered list, Quote, Code, Divider, Link to a note. A Nosia item ("✦ Summarise with Nosia") is shown in the signal style but is **out of scope to implement in this release** unless trivial; if not implemented, omit it rather than show a dead item.
- **Floating toolbar on selection:** Bold, Italic, Link, Heading, Strike/Code; it replaces the separate "Formatting" toggle from the 2026-11-22 writing-space spec. The toolbar must stay keyboard-reachable and work on touch devices (fall back to a docked toolbar on small screens).
- **Hover "+" affordance** at the left of the current block opens the slash menu. No drag handle.
- **To-do lists:** Lexxy checklists (`li` with `role="checkbox"` and `aria-checked`). The `Note::Body` sanitizer must preserve checklist markup and checked state across save/reload; checked items render struck-through in tertiary ink. Checklist text stays in the plain-text projection (search, embeddings), state is not part of it.
- **Markdown shortcuts** that Lexxy already supports (`#`, `-`, `1.`, `>`, ``` ``` ```) stay enabled.

### Links between notes

- **Insert:** typing `[[` opens a Lexxy prompt that searches active notes of the current account by title as you type (server-filtered, bounded results, shows icon + folder path). Choosing one inserts a link whose text is the note title and whose `href` is the account-qualified note URL (`account_note_path`) — the same format the Markdown import already produces, so imported links count too.
- **Create from link:** when nothing matches, the last item is "Create note “X”". It creates an empty-bodied note titled X in the current note's folder and links it, without leaving the current note. (This is an explicit exception to "do not persist an untouched draft": the user asked for the note by name.)
- **Rendering:** internal links show a small ◆ marker and ink underline; external links keep a normal style. A link to a trashed or purged note stays in the text, rendered struck-through/inert with a tooltip ("In trash" / "Deleted"), and is never followed into another account.
- **Persistence:** derive outgoing links from the saved, sanitized body on each content save (like hashtags): parse `href`s that resolve to a note **in the same account**, ignore everything else, deduplicate, store as link records (source note → target note). Links to notes in other accounts are ignored.
- **Backfill:** existing notes (including earlier imports) get their link records once, through an idempotent Solid Queue job enqueued at deploy (e.g. by a data migration that only enqueues; the migration must not load app models beyond enqueueing). *(Claude's call.)*
- **Unsaved drafts:** the existing rule stands — a new draft is saved only after a user edit. Inserting a `[[` link or clicking "+ Link" *is* a user edit, so it goes through normal autosave. "Create note “X”" saves only the target note; the source draft follows its normal autosave. On a draft with no id yet, live suggestions work (they query by text), while "Mentioned in" and the mini-map show a quiet empty state ("Connections appear once the note is saved"). *(Claude's call.)*

### Atelier panel (right)

Collapsible (toggle in the top bar, remembered per user/browser); collapsed by default on medium screens; on mobile it becomes a bottom sheet/tab opened on demand. Three sections:

1. **"You already wrote about this" (live suggestions).**
   - When the user pauses typing ~2s and the paragraph around the caret changed meaningfully (non-trivial length, e.g. ≥ ~8 words), the client asks the server for neighbours of that paragraph's text. The server embeds it with the configured embedding provider (`Chunk.embed_text`, `private_input: true`) and ranks **current, visible note chunks of the same account** (`Chunk.current_note_chunks`), excluding the current note and notes it already links to. Return the top 3–5 distinct notes with icon, title, folder, a short matching excerpt, and "+ Link".
   - Before any typing (on open) and as a fallback when the provider is unavailable, use the current note's own published chunks as the query (no provider call). If neither is possible, show a calm empty state, not an error.
   - "+ Link" appends a link to that note at the end of the body ("Related: ◆Note") through the editor (so autosave, conflict detection and link extraction run as usual).
   - Results update without reshuffling while the pointer/focus is inside the section; a "● LIVE" mono indicator in signal green shows activity.
   - Privacy and cost: this sends the current paragraph to the same embedding provider that already receives the note at indexing time; nothing else. Record each live query as a `TokenUsage` of kind `embedding` in the account, with the note as source when it is saved (no source for an unsaved draft) and no chat; it then appears in the account's existing token totals. No new kind or source type. *(Claude's call.)* Rate-limit per user. Notes workspace copy already explains that notes are sent to the configured providers; extend it to mention live suggestions.
2. **"Mentioned in" (backlinks).** Active notes in the same account that link to this note, with icon, title, and the sentence containing the link. Trashed sources are excluded (same active rule as everywhere).
3. **"Around this note" (local mini-map).** A small graph: the current note, its outgoing links and backlinks (1 hop), plus the top live suggestion as a dashed signal-green edge. Clicking a node opens that note. Static layout is fine (no physics animation); cap the node count (~12) and fade overflow.

### Sidebar and navigation

- Header: `nosia. notes` wordmark and the account switcher; a search field with a `⌘K` hint; a primary ink "+ New note" button.
- **No middle list pane** (user's choice, option 1 of 3). The layout is `sidebar tree | main area | Atelier panel`.
- **Tree:** folders with their notes nested Notion-style, with icons; pinned notes first within their folder; folders expand/collapse (state remembered per browser); large folders load notes in pages ("Show more") rather than all at once. Tags as mono chips below; "All notes" and Trash entries.
- **List pages in the main area:** selecting a tag, "All notes", Trash, or submitting a search replaces the note in the main area with a list page in the same identity: icon, title (or localized "Untitled"), short preview, folder path, last content-edit date; paginated as today. Opening a note from a list page keeps the existing "return to the originating list" behaviour (Back returns to that tag/search/All notes with its state). Trash keeps its existing branch presentation and actions, restyled.
- **Search field** in the sidebar submits the existing literal search and shows results as a list page; `⌘K` is the quick switcher (below).
- **Responsive:** wide screens show tree + main + panel; medium screens collapse the panel (and open the tree on demand, as today); phones show one view at a time (tree → list page or note → panel as a sheet), keeping the current focus-return and back behaviour.
- Existing routes and screen modes in `notes/workspaces/show` are adapted rather than replaced where possible; the list partial's responsibilities move to the main-area list page.
- `⌘K` opens a quick switcher: jump to any note by title, or run a command (New note, New folder, toggle panel). It uses the existing literal search (no AI call).

## Constraints

- Rails 8 + Hotwire (Turbo, Stimulus), importmap (no JS build step), Lexxy 0.9.23 (Lexical-based), Tailwind + `app/assets/stylesheets/nosia/*.css`, PostgreSQL + pgvector, Solid Queue, RubyLLM. Follow AGENTS.md invariants: account isolation via tenant scoping, LLM/embeddings only via RubyLLM, structured logs, `EMBEDDING_DIMENSIONS` never hardcoded, jobs via Solid Queue.
- Preserve the existing Notes behaviour and tests: autosave revisions and conflict UI, trash/restore/purge, hashtags, import, indexing, chat retrieval and citations.
- French and English copy; light and dark themes; keyboard access with visible focus; 44px touch targets; breakpoints from 375px phone to 1440px desktop.
- The user does not want other parts of the app touched; changes outside Notes are limited to what Notes strictly needs (e.g. sanitizer, a migration, shared helpers).

## Approaches considered

1. **Extend Lexxy + live panel via paragraph embedding — chosen.** Keeps storage, hashtags, import, search and indexing intact; Lexxy prompts support multi-character triggers (`[[`) and `/`. Cost: one small embedding call per meaningful pause.
2. Extend Lexxy + panel from the saved index only. No extra provider calls, but indexing runs ~30s after save, so suggestions lag 30–60s and the "writes with you" promise is lost. Kept as the fallback path inside approach 1.
3. Replace Lexxy with a block editor (Tiptap/BlockNote). True Notion parity including block drag, but changes the storage format and everything derived from it, likely needs React/a build step, roughly double the work.

## Decisions log

- Stages ordered 2 → 1 → 3 (connect, then capture, then brief). — user: "ok part sur ta recommandation 2 → 1 → 3."
- Full editor UX/UI redesign, Notion-like, agency-grade. — user, after the first link proposal.
- Identity "Encre & Signal" (B). — user: "go B".
- Identity applies to Notes only for now. — user: "on va se concentrer sur les notes on verra après le reste".
- Editor layout "Atelier" (B) with A's editing features. — user: "B".
- Editor first, global map right after. — user.
- Approach 1 (extend Lexxy, live panel). — user: "go piste 1".
- Remove the middle list pane; tags, All notes, search and Trash become list pages in the main area. — user: "1".
- No block drag handles in this release; "Today" and "À trier" deferred to the capture stage. — proposed by Claude, not objected to.

## Left to the builder

- Exact component structure, Stimulus controller split, and CSS organisation (keep it inside the Notes stylesheet scope).
- Link record schema and extraction details (follow existing conventions in this codebase: integer ids, `account_id`, as the Notes tables do).
- Debounce timings, rate-limit numbers, "meaningful change" heuristic, excerpt length, mini-map layout algorithm.
- Emoji picker implementation (small built-in curated set is acceptable).
- Test split: Minitest model/integration tests for link extraction, backlinks visibility, neighbour isolation (account, trash, current note excluded), sanitizer checklist round-trip; system tests for `/`, `[[` insert/create, floating toolbar, panel collapse, both themes, FR/EN, phone/tablet/desktop.

## Open questions

None. Builder check answered: list pane (user: option 1, "1"); unsaved drafts, citation icons, usage accounting and link backfill (Claude's calls, marked above).

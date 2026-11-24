# Notes Atelier Editor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the Notes workspace into a Notion-like "Atelier" editor in the "Encre & Signal" identity, with note-to-note links, backlinks, a local mini-map and live related-note suggestions.

**Architecture:** Keep Lexxy and the existing revisioned `Note` write path. Derive `NoteLink` records from the saved body exactly like hashtags (`Note::Editable#apply_content!`). Restyle Notes through CSS custom properties scoped to `.n-notes`. Replace the middle list pane with list pages in the main area. Add a right-hand Atelier panel fed by a connections endpoint (backlinks, mini-map) and a POST suggestions endpoint that embeds the paragraph being written and ranks visible note chunks with `neighbor`.

**Tech Stack:** Rails 8.1, Hotwire (Turbo + Stimulus via importmap, no build step), Lexxy 0.9.23 (Lexical), Propshaft, Tailwind + `app/assets/stylesheets/nosia/*.css`, PostgreSQL + pgvector (`neighbor` gem), Solid Queue, RubyLLM, Minitest + Capybara/Selenium system tests.

**Spec:** `docs/superpowers/specs/2026-11-24-notes-atelier-editor-design.md` (read it first; it builds on `docs/superpowers/specs/2026-11-21-notes-workspace-design.md`).

## Global Constraints

- Scope: Notes only. Do not change chat, sources, settings, the Orbite rail, or the global logo. Outside-Notes changes are limited to what Notes strictly needs.
- Identity tokens (light): Paper `#faf9f6`; Stone `#efece6` / `#f4f2ed`; Lead `#8a857b`; Ink `#16150f` (text at ~92% / 62% / 40% opacity); hairline Ink ~9%; Signal `#1fcf5d`, signal text `#12a046`, signal tint 12%.
- Identity tokens (dark): base `#121210`, surface `#1c1b18`, light ink `#ecebe6`, same Signal. Never pure black. Reuse the existing light/dark mechanism.
- Signal rule: green only for Nosia thinking (suggestions, live indicator, ✦ actions, suggested mini-map edge). Primary buttons are Ink; selection states neutral.
- Type: Space Grotesk (titles, headings, wordmark), Inter (UI + body, body 15–16px, ~1.65 line height), JetBrains Mono (tags, dates, keyboard hints, save status). Fonts self-hosted; no runtime request to Google Fonts.
- Craft: 4px grid; radius 6–8px controls, ~12px cards; motion 120–200ms on menus/popovers only; honour `prefers-reduced-motion`; 44px touch targets; visible focus.
- French and English copy for every new string (`config/locales/{en,fr}.nosia_notes.yml`).
- AGENTS.md invariants: account isolation on every query; embeddings only via `Chunk.embed_text` (RubyLLM); structured `Rails.logger` payloads; jobs via Solid Queue; never hardcode embedding dimensions.
- Migrations follow the existing Notes tables: integer `bigint` ids, `account_id bigint null: false`, no foreign keys, explicit indexes (see `db/migrate/20261121000002_create_notes.rb`). Migrations must not load app models (the branch already has one that breaks for lagging databases).
- Preserve existing Notes guarantees and their tests: draft save/replay, revision conflicts, trash/restore/purge, hashtags, literal search, import, indexing, chat retrieval.
- Test fixtures: `test/support/fixtures/chat_accounts` (`accounts(:picker_first)`, `note_folders(:research)`, `notes(:field_notes)`, `users(:picker_owner)`, password `picker-password-123`).

## Review Focus

- A crafted `href` pointing at a note of **another account** (or a non-note path, an absolute URL, a self-link) must never create a link, a backlink, or a mini-map node. → Task 4 tests.
- A very long paragraph (e.g. a pasted 20 kB block) sent to live suggestions must be truncated server-side before embedding, and an over-eager client must hit the rate limit, not the provider. → Task 9 tests.
- The embedding provider down or slow while typing must yield a calm empty state (HTTP 200 with the empty partial), never an error banner or a broken panel. → Task 9 tests.
- Trashed notes: a trashed source never appears in "Mentioned in"/mini-map/suggestions; a link *to* a trashed note renders inert and struck-through, and restoring the note brings both back. → Tasks 4, 8 tests.
- The existing autosave conflict flow must still win when an Atelier action ("+ Link", `[[` insert, icon change) races a newer save by another member. → Tasks 3, 7 tests.

---

### Task 1: Lexxy capability spike (throwaway, decisions recorded)

Lexxy exposes `<lexxy-prompt trigger src remote-filtering insert-editable-text empty-results>` (multi-character triggers supported), the events `lexxy:change`, `lexxy:insert-link`, `lexxy:initialize`, and an `editorElement.contents` API (`insertHtml`, `insertAtCursor`, `createLink`, `applyHeadingFormat`, `applyUnorderedListFormat`, `applyOrderedListFormat`, `toggleBlockquote`, `toggleCodeBlock`, `replaceNodeWithHTML`). This task decides how Tasks 6–7 use them.

**Files:**
- Create (throwaway, not committed): a scratch view or the browser console against `bin/dev`.
- Modify: this plan's "Spike decisions" section at the bottom (commit only that).

- [ ] **Step 1:** On a running Notes editor, confirm a `lexxy-prompt` with `trigger="/"` whose item `<template type="editor">` holds `<h2><br></h2>` (and `insert-editable-text`) produces an editable heading; same for a checklist, quote, code block, divider. If an editor template cannot produce a block, record that the slash menu calls the `contents` API from a Stimulus action instead (prompt item `<template type="editor">` empty + `lexxy:change` hook, or a custom popover).
- [ ] **Step 2:** Confirm `trigger="[["` with `src` + `remote-filtering` fetches `src?filter=<typed text>` and that an editor template `<a href="/accounts/1/notes/5">Title</a>` is inserted as an editable link that survives save (sanitizer keeps `href`).
- [ ] **Step 3:** Find a reliable way to run a side effect when the "Create note “X”" item is chosen (candidates: a click/keydown listener on the prompt menu item before Lexxy handles it; inserting a provisional link then replacing it with `contents.replaceNodeWithHTML`). Record the chosen mechanism.
- [ ] **Step 4:** Confirm how to place Lexxy's toolbar as a floating selection toolbar (Lexxy `toolbar` attribute pointing at an external element vs. repositioning the built-in toolbar) and how to append HTML at the end of the document (`contents.insertHTMLBelowNode` on the last node, or moving the selection to the end before `insertHtml`).
- [ ] **Step 5:** Capture Lexxy's exact checklist HTML (expect `<ul>` with `<li role="checkbox" aria-checked="true|false">` — record any class names) for Task 3.
- [ ] **Step 6:** Write the findings in "Spike decisions" below (one line per question) and commit the plan file.

```bash
git add docs/superpowers/plans/2026-11-24-notes-atelier-editor.md
git commit -m "docs(notes): Record Lexxy spike decisions for the Atelier editor"
```

---

### Task 2: "Encre & Signal" identity scoped to Notes

**Files:**
- Create: `app/assets/fonts/notes/` (WOFF2 from Fontsource, OFL: `@fontsource/inter@5.1.0` 400/500/600/700, `@fontsource/space-grotesk@5.1.0` 500/600/700, `@fontsource/jetbrains-mono@5.1.0` 400/500 — latin + latin-ext subsets; keep each `LICENSE`)
- Create: `app/assets/stylesheets/nosia/notes_identity.css` (`@font-face` + tokens under `.n-notes`, light and dark)
- Create: `app/views/notes/workspaces/_wordmark.html.erb` (`nosia` + `<i>.</i>` + `notes`, accessible name "Nosia Notes")
- Modify: `app/assets/stylesheets/nosia/notes_workspace.css` (consume the tokens; replace hardcoded colours)
- Modify: `app/views/notes/workspaces/show.html.erb` (wordmark replaces the visible "Notes" heading; keep the `h1` text for assistive tech)
- Test: `test/system/notes_workspace_test.rb`, `test/controllers/notes_workspace_test.rb`

**Interfaces:**
- Produces CSS custom properties on `.n-notes`: `--nx-paper --nx-stone --nx-stone-2 --nx-lead --nx-ink --nx-ink-2 --nx-ink-3 --nx-line --nx-signal --nx-signal-text --nx-signal-tint --nx-font-ui --nx-font-display --nx-font-mono`. All later tasks style with these only.

- [ ] **Step 1: Write the failing tests**

```ruby
# test/system/notes_workspace_test.rb
test "notes use the Ink and Signal identity without restyling the rest of the app" do
  orbite_viewport(1440, 900)
  visit account_note_path(@account, @note)
  notes = page.evaluate_script("getComputedStyle(document.querySelector('.n-notes')).getPropertyValue('--nx-paper').trim()")
  assert_equal "#faf9f6", notes
  assert_match "Space Grotesk", page.evaluate_script("getComputedStyle(document.querySelector('.n-notes-wordmark')).fontFamily")
  assert_selector ".n-notes-wordmark i", text: "."
  visit chats_path
  assert_equal "", page.evaluate_script("getComputedStyle(document.body).getPropertyValue('--nx-paper').trim()")
end

# test/controllers/notes_workspace_test.rb
test "notes pages request no third-party fonts" do
  sign_in_as users(:picker_owner)   # use the file's existing sign-in helper
  get account_note_path(accounts(:picker_first), notes(:field_notes))
  assert_no_match %r{fonts\.(googleapis|gstatic)\.com}, response.body
end
```

Also add a dark-theme assertion using the suite's existing theme toggle helper: `--nx-paper` resolves to `#121210`.

- [ ] **Step 2:** Run `bin/rails test test/controllers/notes_workspace_test.rb && bin/rails test:system TEST=test/system/notes_workspace_test.rb -n "/Ink and Signal/"` — expect FAIL (property empty).
- [ ] **Step 3:** Implement the font files, `notes_identity.css`, the wordmark partial and the token swap in `notes_workspace.css`.
- [ ] **Step 4:** Re-run the two tests — PASS. Run the whole Notes system file; fix only assertions that pinned old colours/text (keep behavioural assertions).
- [ ] **Step 5:** Commit: `feat(notes): Apply the Ink and Signal identity to Notes`.

---

### Task 3: Checklists and page icons

**Files:**
- Modify: `app/models/note/body.rb` (allow checklist markup recorded in Task 1, Step 5: `role` and `aria-checked` on `li`, plus any required class — scrub any other values)
- Create: `db/migrate/20261124000001_add_icon_to_notes.rb` (`add_column :notes, :icon, :string, limit: 32`)
- Create: `app/models/note/iconic.rb`; include in `Note`
- Create: `app/controllers/notes/note_icons_controller.rb`; route `resource :icon, only: :update, controller: "note_icons"` inside `resources :notes`
- Create: `app/helpers/notes/icons_helper.rb` (or the existing Notes helper module)
- Create: `app/views/notes/workspaces/_icon_picker.html.erb` (curated emoji grid, ~48 items, keyboard navigable) + `app/javascript/controllers/note_icon_controller.js`
- Test: `test/models/note_test.rb`, `test/controllers/notes/note_icons_test.rb`

**Interfaces:**
- Produces: `Note#change_icon!(icon)` → `Note` (nil clears; raises `ActiveRecord::RecordInvalid` unless nil or exactly one grapheme cluster containing `\p{Extended_Pictographic}` and ≤ 32 bytes; raises `Note::Unavailable` if inactive; does **not** change `content_revision`/`content_updated_at`/embedding state).
- Produces: helper `notes_icon(note) → String` (the icon or the neutral glyph `"◇"`), used by every later view.

- [ ] **Step 1: Write the failing tests**

```ruby
test "checklist state survives canonicalization" do
  html = %(<ul><li role="checkbox" aria-checked="true">Send devis</li><li role="checkbox" aria-checked="false">Call Karim</li></ul>)
  body = Note::Body.new(html)
  assert_includes body.html, %(aria-checked="true")
  assert_includes body.html, %(role="checkbox")
  assert_equal "Send devis\nCall Karim", body.text
  refute_includes Note::Body.new(%(<p role="button" aria-checked="true">x</p>)).html, "role="
end

test "icon is metadata, validated as one emoji" do
  @note.change_icon!("📞")
  assert_equal "📞", @note.reload.icon
  assert_equal @note.content_revision, @note.reload.content_revision
  assert_raises(ActiveRecord::RecordInvalid) { @note.change_icon!("ab") }
  assert_raises(ActiveRecord::RecordInvalid) { @note.change_icon!("📞📄") }
  @note.change_icon!(nil)
  assert_nil @note.reload.icon
end
```

Controller test: PATCH `account_note_icon_path(account, note)` with `icon: "📄"` → 200/turbo-stream for a member; 404 for a note of another account; 422 (or the existing unavailable rendering) for a trashed note.

- [ ] **Step 2:** Run `bin/rails test test/models/note_test.rb test/controllers/notes/note_icons_test.rb` — FAIL.
- [ ] **Step 3:** Implement sanitizer change, migration, concern, controller (inside `with_notes_write`), helper, picker partial + Stimulus controller (PATCH via `fetch` with CSRF, update the icon in place).
- [ ] **Step 4:** Run the same tests plus `test/models/notes_trash_test.rb` — PASS.
- [ ] **Step 5:** Commit: `feat(notes): Keep checklist state and add page icons`.

---

### Task 4: Note links, backlinks and backfill

**Files:**
- Create: `db/migrate/20261124000002_create_note_links.rb` — `note_links(account_id bigint not null, source_note_id bigint not null, target_note_id bigint not null, timestamps)`, unique index `[source_note_id, target_note_id]`, index `[target_note_id, source_note_id]`, index `[account_id]`
- Create: `app/models/note_link.rb`
- Create: `app/models/note/linkable.rb`; include in `Note`
- Modify: `app/models/note/body.rb` (add `link_hrefs`)
- Modify: `app/models/note/editable.rb:162` (call `Note::Linkable.sync(self, body.link_hrefs)` right after `Note::Taggable.sync`)
- Create: `app/jobs/note/link_backfill_job.rb`
- Create: `db/migrate/20261124000003_enqueue_note_link_backfill.rb` (`up`: `Note::LinkBackfillJob.perform_later if defined?(Note::LinkBackfillJob)`; `down`: no-op)
- Test: `test/models/note_link_test.rb`, `test/jobs/note/link_backfill_job_test.rb`

**Interfaces:**
- Produces: `Note::Body#link_hrefs → Array<String>` (unique raw `href` values of `a` elements, document order).
- Produces: `Note::Linkable.sync(note, hrefs)` (called inside the account-locked content write) — resolves each href with `NOTE_PATH = %r{\A/accounts/(?<account_id>\d+)/notes/(?<id>\d+)(?:[/?#]|\z)}`, keeps only `account_id == note.account_id`, existing notes of that account, not `note.id`; replaces the note's outgoing links.
- Produces: `Note#backlinks → ActiveRecord::Relation<Note>` (active notes of the same account linking to this one), `Note#linked_notes → ActiveRecord::Relation<Note>` (active targets), `Note#backlink_excerpt(source) → String` (plain text of the source block containing the first link to this note, squished, ≤ 160 chars).
- Associations: `has_many :outgoing_links, class_name: "NoteLink", foreign_key: :source_note_id, dependent: :delete_all`; `has_many :incoming_links, class_name: "NoteLink", foreign_key: :target_note_id, dependent: :delete_all`.
- Produces: `Note::LinkBackfillJob#perform` — every note, in batches of 500, re-derives links from `body_html` under the same account lock the content write uses; idempotent.

- [ ] **Step 1: Write the failing tests**

```ruby
test "links come from saved hrefs in the same account only" do
  target = save_draft(title: "Refonte v2", body_html: "<p>x</p>")
  other  = notes(:other_account_note)   # add this fixture in another account if absent
  html = %(<p><a href="/accounts/#{@account.id}/notes/#{target.id}">Refonte v2</a>
           <a href="/accounts/#{other.account_id}/notes/#{other.id}">x</a>
           <a href="https://example.com/accounts/#{@account.id}/notes/#{target.id}">abs</a>
           <a href="/accounts/#{@account.id}/notes/999999">gone</a></p>)
  source = save_draft(title: "Appel Dupont", body_html: html)
  source.edit_content!(expected_revision: 1, title: "Appel Dupont",
    body_html: html + %(<p><a href="/accounts/#{@account.id}/notes/#{source.id}">self</a></p>))

  assert_equal [ target.id ], source.linked_notes.ids
  assert_equal [ source.id ], target.backlinks.ids
  assert_match "Refonte v2", target.backlink_excerpt(source)
end

test "trashed sources leave backlinks and return on restore" do
  # trash `source` with the existing trashing API → target.backlinks empty; restore → present again
end

test "editing the body removes stale links; purge removes rows" do
  # edit to a body without the link → target.backlinks empty; purge source → NoteLink.count unchanged by orphans
end
```

Job test: notes saved before links existed (insert a note body with a link via `update_columns`, delete its `NoteLink`s) → `perform_now` recreates exactly one link; running twice keeps one.

- [ ] **Step 2:** Run `bin/rails test test/models/note_link_test.rb test/jobs/note/link_backfill_job_test.rb` — FAIL.
- [ ] **Step 3:** Implement migrations, model, concern, `link_hrefs`, the `apply_content!` hook, the job.
- [ ] **Step 4:** Run those tests and `bin/rails test test/models/note_test.rb test/models/note_import_test.rb` (imports produce links through the same write path) — PASS. Then `bin/rails db:migrate` on the dev DB and check `NoteLink.count` grows once the job runs.
- [ ] **Step 5:** Commit: `feat(notes): Derive note links and backlinks from saved bodies`.

---

### Task 5: Atelier layout — tree with notes, list pages, top bar

**Files:**
- Modify: `app/views/notes/workspaces/show.html.erb` (columns: sidebar | main | `_atelier` slot; main shows `_editor` when `@note`, otherwise `_list_page`; trash keeps `_trash`)
- Rename/Modify: `app/views/notes/workspaces/_list.html.erb` → `_list_page.html.erb` (icon, title, preview, folder path, mono date; same pagination and options)
- Modify: `app/views/notes/workspaces/_sidebar.html.erb` (wordmark + account switcher, search field moved here, ink "+ New note", tree, tags as mono chips, All notes, Trash)
- Modify: `app/views/notes/workspaces/_folder_tree.html.erb` (each folder `<details>` contains a lazy `turbo_frame_tag dom_id(folder, :tree_notes), src: account_note_folder_tree_notes_path(account, folder), loading: :lazy`)
- Create: `app/controllers/notes/folder_tree_notes_controller.rb`, route `resource :tree_notes, only: :show, controller: "folder_tree_notes"` inside `resources :note_folders`; view `app/views/notes/folder_tree_notes/show.html.erb`
- Modify: `app/views/notes/workspaces/_editor_heading.html.erb` (top bar: breadcrumb, save status, panel toggle, actions menu)
- Modify: `app/controllers/concerns/notes_workspace_rendering.rb` (folder screen → list page; keep `list_options` / return-to-list behaviour)
- Modify: `app/javascript/controllers/notes_navigation_controller.js` (phone: tree → list page or note → panel sheet; remembered open folders in `localStorage` wrapped in try/catch)
- Modify: `app/assets/stylesheets/nosia/notes_workspace.css`
- Test: `test/system/notes_workspace_test.rb`, `test/controllers/notes_workspace_test.rb`, `test/controllers/notes/folder_tree_notes_test.rb`

**Interfaces:**
- Produces: `GET /accounts/:account_id/note-folders/:note_folder_id/tree_notes?page=N` → turbo frame listing that folder's active notes (pinned first, then `content_updated_at desc, id desc`), 50 per page with a "Show more" link to `page+1`, each item `notes_icon` + title linking to `account_note_path`.
- Produces: DOM hooks used by later tasks: `[data-notes-atelier]` (panel container), `[data-notes-main]`, `[data-notes-tree]`, `[data-notes-panel-toggle]`.

- [ ] **Step 1: Write the failing tests**

```ruby
# controller
test "tree notes are paged, pinned first, account scoped" do
  # 51 notes in @folder, one pinned → first item is the pinned note, "Show more" present, page 2 has 1 item
  # another account's folder id → 404
end

# system
test "atelier layout has no list pane and opens lists in the main area" do
  orbite_viewport(1440, 900)
  visit account_note_path(@account, @note)
  assert_no_selector ".n-notes-list"
  assert_selector "[data-notes-tree]"
  find("[data-notes-tree] summary", match: :first).click
  assert_selector "[data-notes-tree] a", text: @note.title
  click_on "#" + notes(:field_notes).note_tags.first.key   # tag chip
  assert_selector "[data-notes-main] [data-notes-list-page]"
  click_on @note.title
  click_on I18n.t("nosia.notes.back")
  assert_selector "[data-notes-main] [data-notes-list-page]"    # returns to the tag list
end
```

Also: phone viewport (375×650) shows one view at a time and Back returns focus to the originating link; search from the sidebar shows results with folder paths in the main area.

- [ ] **Step 2:** Run the new tests — FAIL.
- [ ] **Step 3:** Implement the layout. Then run the full `test/system/notes_workspace_test.rb` and `test/controllers/notes_workspace_test.rb`: update selectors that referenced the removed list pane to the list page (keep every behaviour assertion: pins, paths, pagination, return-to-list, focus, trash).
- [ ] **Step 4:** All Notes tests PASS: `bin/rails test test/controllers/notes* test/models/note* && bin/rails test:system TEST=test/system/notes_workspace_test.rb`.
- [ ] **Step 5:** Commit: `feat(notes): Atelier layout with folder tree notes and list pages`.

---

### Task 6: Notion-like writing — page header, slash menu, floating toolbar, "+"

Uses the mechanisms recorded in Task 1.

**Files:**
- Modify: `app/views/notes/workspaces/_editor.html.erb` (icon button + picker above title; large title; meta line with mono tag chips; remove the "Formatting" toggle row; add the slash prompt and floating toolbar; keep every autosave target/action)
- Create: `app/views/notes/workspaces/_slash_menu.html.erb` (items: Heading, Subheading, To-do list, Bulleted list, Numbered list, Quote, Code, Divider, Link to a note — icon + label + one-line hint, all i18n)
- Create: `app/javascript/controllers/note_editor_controller.js` (Enter in title → focus body; hover "+" at current block opens the slash menu; floating toolbar show/position on selection, docked on `max-width: 640px`; Escape closes)
- Modify: `app/javascript/controllers/note_autosave_controller.js` only to drop the formatting-toggle code paths
- Modify: `app/assets/stylesheets/nosia/notes_workspace.css`, `app/assets/stylesheets/nosia/lexxy.css` (Notes-scoped selectors only: `.n-notes lexxy-editor …`)
- Modify: `config/locales/{en,fr}.nosia_notes.yml`
- Test: `test/system/notes_workspace_test.rb`

**Interfaces:**
- Consumes: `notes_icon`, `_icon_picker` (Task 3); DOM hooks (Task 5).
- Produces: Stimulus controller `note-editor` with action `note-editor#openSlashMenu` (used by Task 7's "Link to a note" item to chain into the `[[` picker).

- [ ] **Step 1: Write the failing system tests**

```ruby
test "slash menu formats blocks and the result survives save" do
  visit account_note_path(@account, @note)
  editor = find("#notes-body [contenteditable]")
  editor.click
  editor.send_keys([:control, :end], :enter, "/")
  assert_selector "[data-notes-slash-menu]", text: I18n.t("nosia.notes.slash.todo")
  editor.send_keys("todo", :enter, "Relancer l'acompte")
  assert_selector "[role=status]", text: I18n.t("nosia.notes.saved")
  visit account_note_path(@account, @note)
  assert_selector "#notes-body li[role=checkbox]", text: "Relancer l'acompte"
end

test "selection shows the floating toolbar and Enter in the title moves to the body" do
  # select a word → [data-notes-floating-toolbar] visible, Bold applies <strong>; Escape hides it
  # focus title, press Enter → document.activeElement is inside #notes-body
end
```

Plus: keyboard-only path reaches the "+" button, the slash menu items and the toolbar; phone viewport shows the docked toolbar; existing conflict test still passes after an edit made via the slash menu.

- [ ] **Step 2:** Run them — FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the Notes system file — PASS (including the existing autosave/conflict tests).
- [ ] **Step 5:** Commit: `feat(notes): Notion-like page header, slash menu and floating toolbar`.

---

### Task 7: `[[` link picker, create-from-link, link rendering

**Files:**
- Create: `app/controllers/notes/link_options_controller.rb`; route `resources :note_link_options, path: "note-link-options", only: :index, controller: "link_options"` in the Notes scope; views `index.html.erb` (Lexxy prompt items) and `index.json.jbuilder` (for Task 10)
- Create: `app/controllers/notes/linked_notes_controller.rb`; route `resources :linked_notes, path: "linked-notes", only: :create, controller: "linked_notes"` in the Notes scope
- Modify: `app/views/notes/workspaces/_editor.html.erb` (add `<lexxy-prompt trigger="[[" src=… remote-filtering insert-editable-text>`)
- Create: `app/javascript/controllers/note_link_picker_controller.js` (create-from-link mechanism from Task 1, Step 3)
- Modify: `app/assets/stylesheets/nosia/notes_workspace.css` (◆ marker for `a[href*="/notes/"]` inside `.n-notes`; `[data-note-link-state=trashed|missing]` struck and inert)
- Create: `app/javascript/controllers/note_link_state_controller.js` (after render, marks internal links whose target id is not in the rendered `data-note-link-state-active-ids-value`)
- Test: `test/controllers/notes/link_options_test.rb`, `test/controllers/notes/linked_notes_test.rb`, `test/system/notes_workspace_test.rb`

**Interfaces:**
- Produces: `GET /accounts/:account_id/note-link-options?filter=q` → up to 8 active notes of the account matching `Note.search_literal(q)` on title first (title prefix ranked above substring), each item showing icon + title + folder path; editor template `<a href="#{account_note_path(account, note)}">#{note.display_title}</a>`; when nothing matches exactly, last item "Create note “q”". JSON: `[{id, title, icon, path, url}]`.
- Produces: `POST /accounts/:account_id/linked-notes` with `title`, `folder_id` → creates an active note (title only, empty body) in that folder through `Note.save_draft!` with a fresh `draft_key`; responds `201 {id, url, title}`; reuses an existing active note with the same exact title in that folder instead of creating a duplicate.
- Produces: the editor exposes the account's active note ids for the current links via `data-note-link-state-active-ids-value` (from `note.linked_notes.ids`).

- [ ] **Step 1: Write the failing tests**

```ruby
test "link options search the account's active notes only" do
  get account_note_link_options_path(@account, filter: "field"), as: :html
  assert_includes response.body, account_note_path(@account, @note)
  # trashed note and other-account note absent; empty filter returns recent notes; filter with no match shows "Create note"
end

test "linked note creation reuses same-title note and stays in the account" do
  post account_linked_notes_path(@account), params: { title: "Refonte v2", folder_id: @folder.id }, as: :json
  assert_response :created
  first = response.parsed_body["id"]
  post account_linked_notes_path(@account), params: { title: "Refonte v2", folder_id: @folder.id }, as: :json
  assert_equal first, response.parsed_body["id"]
  # folder of another account → 404; blank title → 422
end

# system
test "typing [[ links an existing note and creates a missing one" do
  # type "[[Field" → choose → link inserted, saved, target shows "Mentioned in" after Task 8 (assert link href now)
  # type "[[Planning mars" → "Create note “Planning mars”" → new note exists in the same folder, link href points to it, current note not navigated away
end
```

Plus: a link to a trashed note renders with `data-note-link-state="trashed"` and is not followed on click.

- [ ] **Step 2:** Run — FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the three test files — PASS.
- [ ] **Step 5:** Commit: `feat(notes): Link notes with [[ and create notes from links`.

---

### Task 8: Atelier panel — backlinks and local mini-map

**Files:**
- Create: `app/views/notes/workspaces/_atelier.html.erb` (panel shell: header with toggle; three sections; `turbo_frame_tag "note-connections"` lazily loading the connections)
- Create: `app/controllers/notes/connections_controller.rb`; route `resource :connections, only: :show` inside `resources :notes`; view `app/views/notes/connections/show.html.erb` with `_backlinks.html.erb` and `_minimap.html.erb`
- Create: `app/models/note/minimap.rb`
- Create: `app/javascript/controllers/notes_atelier_controller.js` (collapse/expand; state in `localStorage` with try/catch; default collapsed under 1200px; bottom sheet on phones)
- Modify: `config/locales/{en,fr}.nosia_notes.yml`, `app/assets/stylesheets/nosia/notes_workspace.css`
- Test: `test/models/note/minimap_test.rb`, `test/controllers/notes/connections_test.rb`, `test/system/notes_workspace_test.rb`

**Interfaces:**
- Consumes: `Note#backlinks`, `Note#linked_notes`, `Note#backlink_excerpt` (Task 4); `notes_icon` (Task 3).
- Produces: `Note::Minimap.new(note, suggested: nil).nodes → Array<Node>` where `Node = Data.define(:note, :x, :y, :kind)` (`kind ∈ :center, :link, :backlink, :suggested`), center at (0.5, 0.5), others evenly on a circle radius 0.36 in a unit square, at most 12 nodes (links first, then backlinks, then the suggestion), duplicates (a note both linked and linking) appear once as `:link`. The view renders an SVG with links to `account_note_path`.
- Produces: unsaved draft → the panel renders the "Connections appear once the note is saved" empty state for backlinks and mini-map.

- [ ] **Step 1: Write the failing tests**

```ruby
test "minimap places center first and caps nodes" do
  # note with 15 links → nodes.size == 12, nodes.first.kind == :center, (x,y) == (0.5,0.5)
  # suggested note appears with kind :suggested when room remains
end

test "connections show active backlinks with their sentence" do
  # source links to @note → GET account_note_connections_path(@account, @note) includes source title and excerpt
  # trash source → excluded; other account's note id → 404
end
```

System: panel toggles with `[data-notes-panel-toggle]`, keeps state across visits, is collapsed by default at 1024px, opens as a sheet at 375px; clicking a mini-map node opens that note.

- [ ] **Step 2:** Run — FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run — PASS.
- [ ] **Step 5:** Commit: `feat(notes): Atelier panel with backlinks and local mini-map`.

---

### Task 9: Live suggestions ("You already wrote about this")

**Files:**
- Create: `app/models/note/suggestions.rb`
- Create: `app/controllers/notes/suggestions_controller.rb`; route `resources :note_suggestions, path: "note-suggestions", only: :create, controller: "suggestions"` in the Notes scope (POST so paragraph text never appears in URLs or access logs); view `app/views/notes/suggestions/create.html.erb` (cards: icon, title, folder, excerpt, "+ Link"; or the empty state)
- Create: `app/javascript/controllers/note_suggestions_controller.js` (on `lexxy:change`, take the text of the block containing the caret; after 2000 ms idle and if it has ≥ 8 words and differs from the last query, POST `{note_id, text}`; swap the section without reshuffling while focus/pointer is inside it; show the "● LIVE" indicator while a request is in flight; "+ Link" appends `Related: <a href=…>Title</a>` at the end of the body via the mechanism from Task 1, Step 4 so autosave runs)
- Modify: `app/views/notes/workspaces/_atelier.html.erb`, `app/views/notes/connections/show.html.erb` (initial suggestions from the saved note)
- Modify: `app/views/notes/workspaces/_editor.html.erb:40` (`index_sharing` copy mentions live suggestions) and `config/locales/{en,fr}.nosia_notes.yml`
- Test: `test/models/note/suggestions_test.rb`, `test/controllers/notes/suggestions_test.rb`

**Interfaces:**
- Consumes: `Chunk.current_note_chunks(account_id)`, `Chunk.embed_text(text, private_input: true)`, `Note#linked_notes`.
- Produces: `Note::Suggestions.new(account:, note: nil)` with
  - `#for_text(text) → Array<Suggestion>`: squish, truncate to `MAX_INPUT = 2_000` chars, return `[]` if fewer than `MIN_WORDS = 8` words; embed; rank `Chunk.current_note_chunks(account.id).where.not(chunkable_id: excluded_ids).nearest_neighbors(:embedding, vector, distance: :cosine).limit(25)`; keep the best chunk per note; return top `LIMIT = 5`; record `TokenUsage.create!(account_id:, kind: :embedding, source: note (nil for drafts), chat_id: nil, model_id: ENV["EMBEDDING_MODEL"], input_tokens:, output_tokens: 0)` when input tokens are positive; on `RubyLLM::Error`, `Faraday::Error` or timeout log `{event: "notes.suggestions.failed", account_id:}` and return `[]`.
  - `#for_note → Array<Suggestion>`: no provider call; query vector = mean of the note's current chunk embeddings; `[]` if none.
  - `Suggestion = Data.define(:note, :excerpt, :distance)`; `excerpt` ≤ 160 chars of the chunk content.
  - `excluded_ids` = the note itself + `note.linked_notes.ids`.
- Controller: `rate_limit to: 20, within: 1.minute, by: -> { Current.user.id }`; `note_id` optional but, when present, must be an active note of the account (else 404); always responds 200 with the partial (empty state on `[]`).

- [ ] **Step 1: Write the failing tests** (stub `Chunk.embed_text`; build chunks with `Chunk.embedding_dimensions`-sized vectors through the existing `test/support/note_retrieval_fixtures.rb` helpers)

```ruby
test "ranks visible notes of the account and excludes self and linked notes" do
  # notes A (current), B (linked from A), C, D (other account), E (trashed) with chunks
  # suggestions = Note::Suggestions.new(account: @account, note: a).for_text("eight words or more about payment terms and deposit")
  # assert_equal [c.id], suggestions.map { _1.note.id }
end

test "short text makes no provider call and long text is truncated" do
  # embed_text not called for "too short"; for 20_000 chars the stub receives ≤ 2_000 chars
end

test "provider failure yields an empty list" do
  # embed_text raises RubyLLM::Error → []
end

test "usage is recorded against the note without a chat" do
  # stub returns tokens.input = 12 → TokenUsage.last has kind "embedding", source == note, chat_id nil
end

# controller
test "suggestions endpoint is POST-only, scoped, rate limited, and calm on failure" do
  # 21st request in a minute → 429; other account's note_id → 404; failing provider → 200 with empty-state copy
end
```

- [ ] **Step 2:** Run — FAIL.
- [ ] **Step 3:** Implement model, controller, view, Stimulus controller.
- [ ] **Step 4:** Run the two files plus the Notes system file (add one system test with `Note::Suggestions` stubbed: typing a long sentence shows a card; "+ Link" appends a link and the save status reaches "saved") — PASS.
- [ ] **Step 5:** Commit: `feat(notes): Live related-note suggestions in the Atelier panel`.

---

### Task 10: ⌘K quick switcher

**Files:**
- Create: `app/views/notes/workspaces/_quick_switcher.html.erb` (`<dialog>`: input, results list, commands New note / New folder / Toggle panel)
- Create: `app/javascript/controllers/notes_quick_switcher_controller.js` (⌘K / Ctrl+K opens; typing queries the JSON from Task 7; arrows + Enter; Escape closes and restores focus)
- Modify: `app/views/notes/workspaces/show.html.erb`, `_sidebar.html.erb` (the `⌘K` hint opens it), locales
- Test: `test/system/notes_workspace_test.rb`

**Interfaces:**
- Consumes: `GET note-link-options.json` (Task 7), `[data-notes-panel-toggle]` (Task 5).

- [ ] **Step 1: Write the failing system test** — Ctrl+K opens the dialog with focus in the input; typing part of `@note.title` and Enter opens that note; Escape returns focus to the previously focused element; "New note" command opens a new draft in the current folder.
- [ ] **Step 2:** Run — FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run — PASS.
- [ ] **Step 5:** Commit: `feat(notes): Quick switcher for notes and commands`.

---

### Task 11: Responsive, accessibility, themes and full verification

**Files:**
- Modify: whatever the checks below reveal, Notes-scoped only.
- Test: `test/system/notes_workspace_test.rb`

- [ ] **Step 1:** Add one system test per viewport (1440×900, 1024×768, 900×768, 375×650, 667×375) × theme (light, dark) asserting: no horizontal scroll (`document.documentElement.scrollWidth <= innerWidth`), visible focus ring on tree link / slash "+" / panel toggle, 44px minimum on those controls, no clipped long French folder names (use an existing long-name fixture or add one).
- [ ] **Step 2:** Run in French and English locales (existing localization helpers in `test/support/localization_fixtures.rb`).
- [ ] **Step 3:** Fix findings.
- [ ] **Step 4:** Full verification:

```bash
bin/rails db:test:prepare
bin/rails test
bin/rails test:system
bundle exec rubocop
bin/brakeman --no-pager
bin/importmap audit
```

Expected: all green; no new Brakeman warnings.
- [ ] **Step 5:** Commit: `test(notes): Verify the Atelier editor across viewports, themes and locales`.

---

## Spike decisions

Verified against Lexxy 0.9.23 in headless Chrome with throwaway system tests (deleted), unless marked "(from source, unverified)". Shared mechanism: Lexxy only *opens, filters and positions* the menus; our Stimulus controller *chooses* the item.

- Slash menu mechanism: `<lexxy-prompt trigger="/" insert-editable-text>` (the attribute is required: our editor has `attachments="false"`, and without it the prompt never arms, from source) as a child of `lexxy-editor` (the `lexxy_rich_text_area` helper accepts a block). Each `<lexxy-prompt-item search="…">` has an empty `<template type="editor"></template>` and puts the action on its menu template, for example `<template type="menu"><span data-kind="command" data-command="setFormatHeadingLarge">Heading</span></template>`. A Stimulus controller on `lexxy-editor` listens in the capture phase for `keydown` (Enter or Tab while `.lexxy-prompt-menu--visible [aria-selected]` exists) and `click` (`.lexxy-prompt-menu__item`). It calls `preventDefault()` and `stopImmediatePropagation()`, so neither Lexical nor Lexxy sees the event. Then, inside `editor.update(…, { discrete: true })`, it removes the trigger and query (`Lexical.$getSelection()`, `lastIndexOf(trigger)`, `sel.setTextNodeRange(node, i, node, offset)`, `sel.removeText()`) and runs the block with `editor.update(() => editor.dispatchCommand(name))`. The names are the Lexxy command strings: `setFormatHeadingLarge|Medium|Small` (h2/h3/h4), `insertQuoteBlock`, `insertCodeBlock`, `insertUnorderedList`, `insertOrderedList` and `insertHorizontalDivider`. For a checklist (Lexxy has no command for it), call `contents.insertHtml('<ul><li aria-checked="false"><br></li></ul>')`; inserting `<h2><br></h2>` the same way also works. Get `Lexical` with `import { Lexical } from "lexxy"`. The menu closes by itself once the trigger text is gone. Do not use editor templates for blocks: Lexxy splices them inside the current `<p>`, which gives invalid `<p><h2>…</h2> Typed</p>` for every block type. Gotcha: `insertHorizontalDivider` leaves the emptied paragraph before the `<hr>` (`<p><br></p><hr><p>…</p>`), so remove that empty paragraph or accept it.
- `[[` prompt insertion: use `<lexxy-prompt trigger="[[" src="<notes picker url>" remote-filtering insert-editable-text supports-space-in-searches empty-results="…">`. It fetches `GET src?filter=<typed text>`, debounced by 200 ms. It also sends `filter=` (empty) when it opens, so the endpoint must handle an empty filter. The endpoint returns bare `<lexxy-prompt-item>` HTML and does no filtering of its own on the client. Lexxy's own insertion is BROKEN for `[[`: `#findReplacementStart` searches `lastIndexOf(trigger[0])`, lands on the second `[`, and does nothing, for both Enter and click (verified: the text stays `[[Fie`). So use the same capture-phase chooser as the slash menu. Remove `[[query`, then call `contents.insertHtml('<a href="/accounts/:id/notes/:id">Title</a>')`, which gives an inline link in the current paragraph, and typing continues after it. The relative `href` survives save through `Note::Body` (stored `<p>See <a href="/accounts/1/notes/5">Field notes</a> and …</p>`). Put `data-href` and `data-title` on the item's menu template; leave the editor template empty.
- Create-from-link side effect: run it in the same capture-phase chooser, since that is where the chosen item is known; the "Create note “X”" item carries `data-kind="create" data-title="X"`. Insert a provisional link at once (`contents.insertHtml('<a href="…/notes/new?title=X">X</a>')`) and start the create request. When it returns, find the link node key from the DOM: `Object.keys(a).find(k => k.startsWith("__lexicalKey"))` on the `<a>` element, or keep the key from a Lexical read. Then call `contents.replaceNodeWithHTML(key, '<a href="/accounts/1/notes/99">X</a>')`. Verified: it replaces the link inline, keeps the following text and saves. Lexxy dispatches no event when a prompt item is chosen; `lexxy:insert-link` fires only for pasted or auto-linked URLs.
- Floating toolbar placement: both options work. (a) The `toolbar="<id>"` attribute on `lexxy-editor` binds an external `<lexxy-toolbar id="<id>">` anywhere in the document (`document.getElementById`; set it in ERB before the editor connects). Our own `<button type="button" name="bold" data-command="bold">` buttons then work on the editor's selection (verified: bold applied, `aria-pressed="true"`). The external toolbar must contain the overflow markup `<lexxy-toolbar-dropdown class="lexxy-editor__toolbar-overflow"><button>…</button><div data-dropdown-panel role="menu" hidden></div></lexxy-toolbar-dropdown>`, or `#refreshOverflow` throws "Cannot read properties of undefined (reading 'toggleAttribute')". Lexxy creates no default toolbar in that case. (b) Restyle the built-in `lexxy-editor > lexxy-toolbar` as `position: fixed` with set top and left (verified: italic applied to the selection). Narrow widths move buttons into its ⋯ overflow menu through a ResizeObserver. Decision: (a), with only the inline buttons we want (bold, italic, strike, code, link), positioned by a Stimulus controller from `getSelection().getRangeAt(0).getBoundingClientRect()` on `selectionchange` while the selection is inside `.lexxy-editor__content` and not collapsed. The positioning itself is not spiked.
- Append-at-end mechanism for "+ Link": `contents.insertHTMLBelowNode(lastKey, '<p><a href="…">Title</a></p>')`. Get `lastKey` from the DOM key of `.lexxy-editor__content`'s `lastElementChild`, or from `editor.getEditorState().read(() => Lexical.$getRoot().getLastChild().getKey())`. Verified: this gives `<p>One</p><ul>…</ul><p><a href="/accounts/1/notes/7">Linked</a></p>`. Gotcha: wrap the link in a `<p>`. A bare `<a>` becomes an invalid top-level node (`…</ul><a href=…>`). An empty note keeps its leading empty `<p>`.
- Lexxy checklist HTML: `editor.value` exports `<ul><li aria-checked="false" value="1">Todo</li><li aria-checked="true" value="2">Done</li></ul>`, with no `role`, no class names and no `__lexicallisttype`. Live editor DOM: `<ul dir="auto"><li role="checkbox" tabindex="-1" aria-checked="true|false" value="N">`. Lexxy adds no checklist classes or CSS, so style `.lexxy-editor__content li[role="checkbox"]` yourself. Import recognises a `<ul>` as a checklist when a child `li` has `aria-checked`. An `<input type=checkbox>` becomes a bullet. Gotchas for Task 3, all verified: (1) the checked state is LOST on import. Lexxy swaps every list item for `EarlyEscapeListItemNode` through `with: () => new EarlyEscapeListItemNode()`, which drops `__checked`, so `aria-checked="true"` reloads as `false`. Re-apply it on `lexxy:initialize` by walking the source HTML's `li[aria-checked]` in order and calling `listItemNode.setChecked(true)` inside `editor.update`, which does export `aria-checked="true"`. (2) Clicking an item does not toggle it; Lexxy does not register Lexical's check-list click handler, so add a click handler that calls `node.toggleChecked()`. (3) `Note::Body` strips `aria-checked` today: the stored value is `<ul><li>A</li><li>B</li></ul>`, which reloads as a bullet list. Add `aria-checked` to `ALLOWED_ATTRIBUTES`.

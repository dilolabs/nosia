require "application_system_test_case"

# Marketing screenshots on fictional demo data (never the real database).
# Run:  MARKETING_SCREENSHOTS=1 bin/rails test test/system/marketing_screenshots_test.rb
# Output: marketing/screenshots/<locale>/ (override with MARKETING_DIR, MARKETING_LOCALE=fr|en).
class MarketingScreenshotsTest < ApplicationSystemTestCase
  PASSWORD = "demo-password-2026"
  DESKTOP = [ 1440, 900, 2 ]
  MOBILE = [ 390, 844, 3 ]

  setup do
    skip "Set MARKETING_SCREENSHOTS=1 to capture marketing screenshots" unless ENV["MARKETING_SCREENSHOTS"]
    @locale = ENV.fetch("MARKETING_LOCALE", "fr")
    @dir = Rails.root.join(ENV.fetch("MARKETING_DIR", "marketing/screenshots"), @locale)
    FileUtils.mkdir_p(@dir)
    @broken_screens = []
    seed_demo
  end

  teardown do
    next unless ENV["MARKETING_SCREENSHOTS"]
    page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride")
    ActsAsTenant.current_tenant = nil
  end

  test "capture the marketing set" do
    use_locale
    viewport(*DESKTOP)

    shot("01-connexion", theme: "light") { visit root_path; assert_selector ".ds-auth-card" }
    sign_in

    %w[light dark].each do |theme|
      suffix = theme == "dark" ? "-sombre" : ""
      shot("02-accueil#{suffix}", theme:) { visit root_path; assert_selector "[data-dashboard]" }
      shot("03-conversation#{suffix}", theme:) do
        visit chat_path(@chat)
        assert_selector ".ds-message-body", text: copy("quatre mois", "four months")
        open_sources
      end
      shot("04-extrait-cite#{suffix}", theme:) { visit chunk_path(@cited, chat_id: @chat.id); assert_selector "[data-chunk-quote]" }
      shot("05-sources#{suffix}", theme:) { visit account_sources_path(@account); assert_selector ".n-source-row", minimum: 4 }
      shot("06-notes#{suffix}", theme:) { visit account_note_path(@account, @note); assert_selector ".n-notes" }
    end

    shot("07-nouvelle-conversation") { visit new_chat_path(account_id: @account.id); assert_selector "form" }
    shot("08-recherche") { visit account_search_path(@account, q: search_term); assert_selector "main" }
    shot("09-historique-cmd-k") do
      visit chat_path(@chat)
      find("body").send_keys([ :control, "k" ])
      assert_selector "[data-history-palette-target='query'], dialog[open]"
    end
    shot("10-source-detail") { visit account_sources_document_path(@account, @document); assert_selector "[data-source-detail]" }
    shot("11-liste-des-notes") { visit account_notes_workspace_path(@account); assert_selector ".n-notes" }
    shot("12-reglages") { visit settings_path; assert_selector "main" }
    shot("13-catalogue-mcp") { visit account_mcp_catalog_index_path(@account); assert_selector "main" }
    shot("14-consommation") { visit account_token_usage_path(@account); assert_selector "main" }

    viewport(*MOBILE)
    %w[light dark].each do |theme|
      suffix = theme == "dark" ? "-sombre" : ""
      shot("20-mobile-accueil#{suffix}", theme:) { visit root_path; assert_selector "[data-dashboard]" }
      shot("21-mobile-conversation#{suffix}", theme:) { visit chat_path(@chat); assert_selector ".ds-message-body", text: copy("quatre mois", "four months") }
    end
    shot("22-mobile-sources") { visit account_sources_path(@account); assert_selector ".n-source-row" }
    shot("23-mobile-notes") { visit account_note_path(@account, @note); assert_selector ".n-notes" }
    shot("24-mobile-extrait-cite") { visit chunk_path(@cited, chat_id: @chat.id); assert_selector "[data-chunk-quote]" }
    shot("25-mobile-navigation") do
      visit account_sources_path(@account)
      find("[data-mobile-tabbar] #workspace-mobile-trigger").click
      assert_selector "dialog#chat-history[open]"
      sleep 0.5
    end

    puts "\nMarketing screenshots: #{@dir}"
    puts "Failed screens:\n#{@broken_screens.join("\n")}" if @broken_screens.any?
  end

  private
    def fr? = @locale == "fr"
    def copy(fr, en) = fr? ? fr : en
    def search_term = copy("télétravail", "remote")

    def use_locale
      agent = page.evaluate_script("navigator.userAgent")
      page.driver.browser.execute_cdp("Network.setUserAgentOverride", userAgent: agent, acceptLanguage: fr? ? "fr-FR,fr" : "en-US,en")
    end

    def viewport(width, height, scale)
      page.current_window.resize_to(width, height)
      page.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride", width:, height:, deviceScaleFactor: scale, mobile: width < 768)
      page.driver.browser.execute_cdp("Emulation.setScrollbarsHidden", hidden: true)
    end

    def sign_in
      visit root_path
      fill_in "email", with: @user.email
      fill_in "password", with: PASSWORD
      find_field("password").send_keys(:enter)
      assert_selector "[data-dashboard]"
    end

    def shot(name, theme: "light")
      page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [ { name: "prefers-color-scheme", value: theme } ])
      page.execute_script("try { localStorage.setItem('color-theme', '#{theme}') } catch (e) {}") if page.current_url.start_with?("http")
      yield
      page.execute_script("document.documentElement.classList.toggle('dark', #{theme == 'dark'})")
      settle
      page.save_screenshot(@dir.join("#{name}.png").to_s)
    rescue StandardError, Minitest::Assertion => error
      @broken_screens << "#{name}: #{error.class}: #{error.message.lines.first(3).join(' ')}"
      page.save_screenshot(@dir.join("_debug-#{name}.png").to_s)
    end

    def settle
      sleep 0.9 # entrance motion and view transitions
      page.evaluate_async_script("const done = arguments[0]; Promise.all(document.getAnimations().filter(a => a.effect?.getTiming().iterations !== Infinity).map(a => a.finished.catch(() => {}))).then(() => requestAnimationFrame(() => done()))")
    end

    def open_sources
      page.execute_script("document.querySelectorAll('#chat-usage-details[open]').forEach(d => d.open = false)")
      page.execute_script("document.querySelectorAll('details[id^=sources_message]').forEach(d => d.open = true)")
    end

    # ── Demo content ─────────────────────────────────────────────────────────────────────────────
    def seed_demo
      @user = User.create!(email: "camille@atelier-lumen.example", password: PASSWORD)
      @account = Account.create_with_system_prompt!(name: "Atelier Lumen", owner: @user)
      ActsAsTenant.current_tenant = @account
      width = Chunk.columns_hash.fetch("embedding").limit
      vector = ->(i) { Array.new(width) { |j| j == i % width ? 1.0 : 0.0 } }

      @document = @account.documents.new(title: copy("Guide d’accueil des collaborateurs 2026", "Employee onboarding guide 2026"), index_status: :indexed, indexed_at: 2.days.ago)
      @document.file.attach(io: StringIO.new("%PDF-1.4\n" + " " * 2_340_000 + "%%EOF"), filename: "guide-accueil-2026.pdf", content_type: "application/pdf")
      @document.save!

      passages = demo_passages
      rows = passages.each_with_index.map do |text, index|
        { account_id: @account.id, chunkable_id: @document.id, chunkable_type: "Document", content: text, embedding: vector.(index),
          metadata: { position: index + 1, relative_position: (index * 100.0 / passages.size).round(1) }, created_at: 2.days.ago, updated_at: 2.days.ago }
      end
      Chunk.insert_all!(rows)
      chunks = @account.chunks.order(Arel.sql("(metadata ->> 'position')::int")).to_a
      @cited = chunks[3]

      policy = @account.texts.create!(title: copy("Politique de télétravail", "Remote work policy"), index_status: :indexed, indexed_at: 1.day.ago,
        data: copy("Le télétravail est ouvert à toutes les équipes, jusqu’à trois jours par semaine.", "Remote work is open to every team, up to three days a week."))
      @account.qnas.create!(question: copy("Comment poser des congés ?", "How do I request time off?"), answer: copy("Depuis l’outil RH, trois semaines à l’avance.", "From the HR tool, three weeks ahead."), index_status: :indexed, indexed_at: 3.days.ago)
      Website.insert_all!([
        { account_id: @account.id, url: "https://www.service-public.fr/particuliers/vosdroits/F2258", title: nil, data: "# #{copy("Congés payés du salarié", "Paid leave for employees")}\n\n#{copy("Droits et calcul des congés.", "Rights and accrual.")}", index_status: Website.index_statuses[:indexed], indexed_at: 4.days.ago, created_at: 4.days.ago, updated_at: 4.days.ago },
        { account_id: @account.id, url: "https://atelier-lumen.example/handbook", title: nil, data: nil, index_status: Website.index_statuses[:pending], indexed_at: nil, created_at: 5.minutes.ago, updated_at: 5.minutes.ago }
      ])
      second_doc = @account.documents.new(title: copy("Convention collective Syntec — résumé", "Collective agreement summary"), index_status: :indexed, indexed_at: 6.days.ago)
      second_doc.file.attach(io: StringIO.new("%PDF-1.4\n" + " " * 860_000 + "%%EOF"), filename: "syntec-resume.pdf", content_type: "application/pdf")
      second_doc.save!

      extra = [ [ second_doc, 24, 6.days.ago ], [ policy, 3, 1.day.ago ], [ @account.qnas.first, 1, 3.days.ago ] ]
      extra.each do |record, count, at|
        Chunk.insert_all!(count.times.map { |i| { account_id: @account.id, chunkable_id: record.id, chunkable_type: record.class.name, content: "#{record.display_title} #{i}",
          embedding: vector.(100 + i), metadata: { position: i + 1 }, created_at: at, updated_at: at } })
        record.update_columns(created_at: at, updated_at: at)
      end
      @document.update_columns(created_at: 2.days.ago, updated_at: 2.days.ago)
      Website.where(account_id: @account.id).find_each do |site|
        next unless site.indexed?
        Chunk.insert_all!(12.times.map { |i| { account_id: @account.id, chunkable_id: site.id, chunkable_type: "Website", content: "page #{i}", embedding: vector.(200 + i), metadata: { position: i + 1 }, created_at: 4.days.ago, updated_at: 4.days.ago } })
      end

      @chat = @user.chats.create!(account: @account, model: "granite3.3:8b", provider: :openai, assume_model_exists: true)
      @chat.messages.create!(role: "user", content: copy("Combien de temps dure la période d’essai pour un cadre, et peut-elle être renouvelée ?", "How long is the probation period for a manager, and can it be renewed?"))
      @chat.messages.create!(role: "assistant", similar_chunk_ids: [ chunks[3].id.to_s, chunks[4].id.to_s ], content: copy(<<~FR, <<~EN))
        Pour un **cadre**, la période d’essai dure **quatre mois** chez Atelier Lumen.

        Elle peut être **renouvelée une fois**, à deux conditions :

        1. l’accord écrit des deux parties ;
        2. une demande faite **au plus tard quinze jours** avant la fin de la période initiale.

        Un entretien de mi-parcours est organisé par le manager pour faire le point sur l’intégration.
      FR
        For a **manager**, the probation period at Atelier Lumen lasts **four months**.

        It can be **renewed once**, on two conditions:

        1. written agreement from both parties;
        2. a request made **at least fifteen days** before the initial period ends.

        The manager holds a mid-point review to check how onboarding is going.
      EN

      older = [
        copy("Résume la politique de télétravail en trois points", "Summarise the remote work policy in three points"),
        copy("Quels documents fournir pour une note de frais ?", "Which documents do I need for an expense claim?"),
        copy("Prépare un mail de bienvenue pour une nouvelle recrue", "Draft a welcome email for a new hire")
      ]
      older.each_with_index do |question, index|
        chat = @user.chats.create!(account: @account, model: "granite3.3:8b", provider: :openai, assume_model_exists: true, created_at: (index + 1).days.ago, updated_at: (index + 1).days.ago)
        chat.messages.create!(role: "user", content: question, created_at: (index + 1).days.ago)
        chat.messages.create!(role: "assistant", content: copy("Voici une proposition.", "Here is a draft."), created_at: (index + 1).days.ago)
      end

      folder = NoteFolder.create!(account: @account, name: copy("Réunions", "Meetings"))
      @note = Note.save_draft!(account: @account, folder:, draft_key: SecureRandom.uuid,
        title: copy("Comité RH — 12 novembre", "HR committee — November 12"), body_html: copy(<<~FR, <<~EN))
          <h2>Décisions</h2><ul><li>Passage à trois jours de télétravail pour toutes les équipes.</li><li>Nouveau parcours d’accueil à partir de janvier.</li></ul>
          <h2>Actions</h2><ul><li>Mettre à jour le guide d’accueil (Camille).</li><li>Former les managers à l’entretien de mi-parcours (Hugo).</li></ul>
          <p>Prochaine réunion le 10 décembre.</p>
        FR
          <h2>Decisions</h2><ul><li>Three remote days a week for every team.</li><li>New onboarding path starting in January.</li></ul>
          <h2>Actions</h2><ul><li>Update the onboarding guide (Camille).</li><li>Train managers on mid-point reviews (Hugo).</li></ul>
          <p>Next meeting on December 10.</p>
        EN
      [ copy("Idées d’ateliers d’équipe", "Team workshop ideas"), copy("Questions fréquentes des nouvelles recrues", "New hire FAQ"), copy("Bilan du trimestre", "Quarter review") ].each do |title|
        Note.save_draft!(account: @account, folder:, draft_key: SecureRandom.uuid, title:, body_html: "<p>#{copy('Brouillon de travail.', 'Working draft.')}</p>")
      end

      7.times do |day|
        TokenUsage.create!(account: @account, chat: @chat, kind: :completion, model_id: "granite3.3:8b",
          input_tokens: 1800 + day * 420 + (day.odd? ? 900 : 0), output_tokens: 600 + day * 150, created_at: day.days.ago)
      end
      @account.recount!
      policy
    end

    def demo_passages
      if fr?
        [
          "Bienvenue chez Atelier Lumen. Ce guide rassemble tout ce qu’il faut savoir pour vos premières semaines : outils, interlocuteurs et rituels d’équipe.",
          "Votre premier jour commence par un petit-déjeuner d’équipe. Votre manager vous remet votre ordinateur, vos accès et le planning des deux premières semaines.",
          "Chaque nouvel arrivant est accompagné par un parrain ou une marraine, disponible pour toutes les questions pratiques pendant les trois premiers mois.",
          "La période d’essai dure quatre mois pour les cadres et deux mois pour les employés. Elle peut être renouvelée une fois, avec l’accord écrit des deux parties, au plus tard quinze jours avant son terme.",
          "Un entretien de mi-parcours est organisé par le manager pour faire le point sur l’intégration et fixer les objectifs des semaines suivantes.",
          "Les congés payés s’acquièrent à raison de 2,5 jours ouvrables par mois. Les demandes se font dans l’outil RH au moins trois semaines à l’avance.",
          "Les notes de frais sont saisies chaque mois avec les justificatifs numérisés. Elles sont remboursées sur la paie du mois suivant."
        ]
      else
        [
          "Welcome to Atelier Lumen. This guide gathers everything you need for your first weeks: tools, contacts and team rituals.",
          "Your first day starts with a team breakfast. Your manager hands over your laptop, your accounts and the plan for your first two weeks.",
          "Every newcomer has a buddy who answers practical questions during the first three months.",
          "The probation period lasts four months for managers and two months for employees. It can be renewed once, with written agreement from both parties, at least fifteen days before it ends.",
          "The manager holds a mid-point review to check how onboarding is going and set goals for the following weeks.",
          "Paid leave accrues at 2.5 working days per month. Requests go through the HR tool at least three weeks ahead.",
          "Expense claims are filed monthly with scanned receipts and repaid with the following month’s salary."
        ]
      end
    end
end

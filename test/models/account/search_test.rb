require "test_helper"
require_relative "../../support/account_experience_fixtures"

class Account::SearchTest < ActiveSupport::TestCase
  include AccountExperienceFixtures

  test "normalizes the query to a bounded literal string" do
    assert_nil Account::Search.new(@first, user: @user, query: nil).query
    assert_nil Account::Search.new(@first, user: @user, query: "   ").query
    assert_nil Account::Search.new(@first, user: @user, query: [ "Research" ]).query
    assert_nil Account::Search.new(@first, user: @user, query: { "a" => "b" }).query
    assert_equal "ab", Account::Search.new(@first, user: @user, query: " a\0b ").query
    assert_equal Account::Search::MAX_QUERY_LENGTH,
      Account::Search.new(@first, user: @user, query: "x" * 500).query.length
  end

  test "a blank search returns nothing without querying" do
    search = Account::Search.new(@first, user: @user, query: "")

    assert_predicate search, :empty?
    assert_empty search.notes
    assert_empty search.chats
    assert_empty search.sources
  end

  test "finds notes, own conversations and sources of the account only" do
    experience(:messages, :overview_member_question).update_columns(content: "Zephyr question from another user")
    experience(:messages, :overview_second_question_27).update_columns(content: "Zephyr question of mine")
    note = Note.save_draft!(account: @second, folder: @second.general_note_folder,
      draft_key: SecureRandom.uuid, title: "Zephyr log", body_html: "")
    text = experience(:texts, :overview_second_text)
    text.update_columns(title: "Zephyr evidence")
    experience(:texts, :overview_first_text).update_columns(title: "Zephyr elsewhere")

    search = Account::Search.new(@second, user: @user, query: "zephyr")

    assert_equal [ note ], search.notes
    assert_equal [ text ], search.sources
    assert_equal [ experience(:chats, :overview_second_chat_27) ], search.chats
  end

  test "wildcards in the query match only literal text" do
    Note.save_draft!(account: @first, folder: @first.general_note_folder,
      draft_key: SecureRandom.uuid, title: "Plain title", body_html: "")

    search = Account::Search.new(@first, user: @user, query: "%")

    assert_empty search.notes
    assert_empty search.chats
    assert_empty search.sources
  end
end

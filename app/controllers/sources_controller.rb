# frozen_string_literal: true

class SourcesController < ApplicationController
  include SourceScoped

  PAGE_SIZE = 50

  def index
    @type   = normalize(params[:type], SourceRow::TYPES, default: "all")
    @status = normalize(params[:status], SourceRow::STATUSES, default: "all")
    @sort   = normalize(params[:sort], SourceRow::SORTS, default: "recent")
    @query  = params[:q].presence
    @page   = [ params[:page].to_i, 1 ].max
    offset  = (@page - 1) * PAGE_SIZE

    @counts = SourceRow.counts_for(source_account)
    @total  = SourceRow.total_for(source_account, type: @type, status: @status, query: @query)
    @rows   = SourceRow.for_account(
      source_account,
      type: @type, status: @status, query: @query, sort: @sort,
      limit: PAGE_SIZE, offset:
    )
    @has_more = offset + @rows.size < @total

    # "Load more" asks for /sources.turbo_stream explicitly. Any other request, such as the
    # redirect Turbo follows after switching account, gets the full page even if it accepts streams.
    if params[:format] == "turbo_stream"
      render formats: :turbo_stream
    else
      render formats: :html
    end
  end

  private
    def normalize(value, allowed, default:)
      allowed.include?(value) ? value : default
    end
end

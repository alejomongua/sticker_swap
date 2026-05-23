module DashboardState
  extend ActiveSupport::Concern

  DUPLICATES_PER_PAGE = 10
  MISSING_ITEMS_PER_PAGE = 10

  private
    def prepare_dashboard_state
      progress_query = InventoryProgressQuery.new(current_user)
      state = current_dashboard_state_params

      @duplicate_mode = duplicate_mode_param(state)
      @duplicate_prefix = state["duplicate_prefix"].to_s.strip.upcase.presence
      @duplicate_code = normalized_code_param(state["duplicate_code"])
      @missing_prefix = state["missing_prefix"].to_s.strip.upcase.presence
      @missing_code = normalized_code_param(state["missing_code"])
      @duplicate_filters = {
        duplicate_prefix: @duplicate_prefix,
        duplicate_code: @duplicate_code,
        duplicate_mode: @duplicate_mode
      }.compact_blank
      @missing_filters = {
        missing_prefix: @missing_prefix,
        missing_code: @missing_code,
        duplicate_mode: @duplicate_mode
      }.compact_blank
      @dashboard_filters = @duplicate_filters.merge(@missing_filters)

      filtered_duplicate_items = duplicate_items_scope(state)
      filtered_missing_items = missing_items_scope(state)

      @duplicate_items_count = filtered_duplicate_items.count
      @duplicate_pages = [ (@duplicate_items_count.to_f / DUPLICATES_PER_PAGE).ceil, 1 ].max
      @duplicate_page = duplicate_page_param(@duplicate_pages, state)
      @duplicate_items = filtered_duplicate_items.offset((@duplicate_page - 1) * DUPLICATES_PER_PAGE).limit(DUPLICATES_PER_PAGE)

      @missing_items_count = filtered_missing_items.count
      @missing_pages = [ (@missing_items_count.to_f / MISSING_ITEMS_PER_PAGE).ceil, 1 ].max
      @missing_page = missing_page_param(@missing_pages, state)
      @missing_items = filtered_missing_items.offset((@missing_page - 1) * MISSING_ITEMS_PER_PAGE).limit(MISSING_ITEMS_PER_PAGE)

      @duplicate_copies_count = current_user.inventory_items.duplicate.sum(:quantity)
      @missing_total_count = current_user.inventory_items.missing.count
      @duplicate_prefixes = sorted_prefixes_for(current_user.inventory_items.duplicate)
      @missing_prefixes = sorted_prefixes_for(current_user.inventory_items.missing)
      @progress_summary = progress_query.summary
      append_alert(inventory_conflicts_alert, now: true)
    end

    def prepare_missing_table_state
      @duplicate_mode = duplicate_mode_param(current_dashboard_state_params)
      @missing_total_count = current_user.inventory_items.missing.count
      @missing_items_by_sticker_id = current_user.missing_items.includes(:sticker).index_by(&:sticker_id)
      @stickers_by_prefix = Sticker.catalog_order.group_by(&:prefix)
    end

    def prepare_import_export_state
      @missing_total_count = current_user.inventory_items.missing.count
      @duplicate_items_count = current_user.inventory_items.duplicate.count
      @duplicate_copies_count = current_user.inventory_items.duplicate.sum(:quantity)
      @missing_codes_text = current_user.missing_codes_text
      @duplicate_codes_text = current_user.duplicate_codes_text
      @public_inventory_share_url = public_inventory_share_url(current_user.public_inventory_share_token) if current_user.public_inventory_share_token.present?
      @external_inventory_text ||= ""
      @external_inventory_match ||= nil
    end

    def current_dashboard_state_params
      @dashboard_state_params ||= params.to_unsafe_h.stringify_keys
    end

    def set_dashboard_state_params(raw_params)
      source = raw_params.respond_to?(:to_unsafe_h) ? raw_params.to_unsafe_h : raw_params.to_h
      @dashboard_state_params = source.stringify_keys
    end

    def duplicate_items_scope(state = current_dashboard_state_params)
      filtered_items_scope(current_user.duplicate_items, prefix: @duplicate_prefix, code: state["duplicate_code"])
    end

    def missing_items_scope(state = current_dashboard_state_params)
      filtered_items_scope(current_user.missing_items, prefix: @missing_prefix, code: state["missing_code"])
    end

    def filtered_items_scope(scope, prefix:, code:)
      filtered_scope = scope
      filtered_scope = filtered_scope.where(stickers: { prefix: prefix }).references(:sticker) if prefix.present?

      return filtered_scope if code.blank?

      parsed_prefix, number = Sticker.split_code(code)
      return filtered_scope.none if number.nil?

      filtered_scope.where(stickers: { prefix: parsed_prefix.to_s, number: number }).references(:sticker)
    end

    def duplicate_mode_param(state = current_dashboard_state_params)
      state["duplicate_mode"].to_s == "bulk" ? "bulk" : "single"
    end

    def duplicate_page_param(total_pages, state = current_dashboard_state_params)
      page = Integer(state["duplicates_page"], exception: false)
      page = 1 if page.nil? || page < 1
      [ page, total_pages ].min
    end

    def missing_page_param(total_pages, state = current_dashboard_state_params)
      page = Integer(state["missing_page"], exception: false)
      page = 1 if page.nil? || page < 1
      [ page, total_pages ].min
    end

    def normalized_code_param(raw_value)
      raw_code = raw_value.to_s.strip
      return if raw_code.empty?

      prefix, number = Sticker.split_code(raw_code)
      return raw_code.upcase if number.nil?

      prefix.present? ? "#{prefix}#{number}" : format("%02d", number)
    end

    def sorted_prefixes_for(scope)
      Sticker.sorted_prefixes(scope.joins(:sticker).distinct.pluck("stickers.prefix"))
    end

end

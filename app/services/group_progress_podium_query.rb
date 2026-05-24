class GroupProgressPodiumQuery
  Entry = Struct.new(
    :user,
    :summary,
    keyword_init: true
  ) do
    def catalog_stickers_count
      summary.catalog_stickers_count
    end

    def missing_items_count
      summary.missing_items_count
    end

    def owned_stickers_count
      summary.owned_stickers_count
    end

    def completion_percentage
      summary.completion_percentage
    end

    def tracked?
      summary.tracked?
    end
  end

  def initialize(group)
    @group = group
  end

  def entries
    @entries ||= group.users.to_a.map do |user|
      Entry.new(user: user, summary: InventoryProgressQuery.new(user).summary)
    end.sort_by do |entry|
      [ entry.tracked? ? 0 : 1, entry.missing_items_count, entry.user.username.downcase ]
    end
  end

  private
    attr_reader :group
end

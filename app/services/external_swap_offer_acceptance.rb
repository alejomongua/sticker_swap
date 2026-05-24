class ExternalSwapOfferAcceptance
  class InvalidState < StandardError; end

  def initialize(external_swap_offer)
    @external_swap_offer = external_swap_offer
  end

  def call
    ExternalSwapOffer.transaction do
      external_swap_offer.lock!
      raise InvalidState, "La propuesta ya fue respondida." unless external_swap_offer.pending?

      inventory_items = load_inventory_items

      external_swap_offer.offered_sticker_ids.each do |sticker_id|
        consume_required_item!(inventory_items, sticker_id, "missing", "Ya no necesitas una de las figuras ofrecidas.")
      end

      external_swap_offer.requested_sticker_ids.each do |sticker_id|
        consume_required_item!(inventory_items, sticker_id, "duplicate", "Ya no tienes una de las figuras solicitadas.")
      end

      external_swap_offer.update!(status: :accepted, responded_at: Time.current)
    end
  end

  private
    attr_reader :external_swap_offer

    def load_inventory_items
      sticker_ids = (external_swap_offer.offered_sticker_ids + external_swap_offer.requested_sticker_ids).uniq

      external_swap_offer.user.inventory_items.lock.where(sticker_id: sticker_ids).index_by do |inventory_item|
        [ inventory_item.sticker_id, inventory_item.status ]
      end
    end

    def consume_required_item!(inventory_items, sticker_id, status, message)
      key = [ sticker_id, status ]
      inventory_item = inventory_items[key]
      raise InvalidState, message if inventory_item.nil?

      inventory_item.consume_one!
      inventory_items.delete(key) unless inventory_item.persisted?
    end
end

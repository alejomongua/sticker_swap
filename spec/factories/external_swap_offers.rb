FactoryBot.define do
  factory :external_swap_offer do
    association :user
    source_inventory_text { "Me faltan\nST: 1\n\nRepetidas\nST: 2" }
    status { :pending }

    transient do
      offered_stickers { [ create(:sticker) ] }
      requested_stickers { [ create(:sticker) ] }
    end

    after(:build) do |offer, evaluator|
      offer.offered_sticker_ids = evaluator.offered_stickers.map(&:id)
      offer.requested_sticker_ids = evaluator.requested_stickers.map(&:id)

      evaluator.offered_stickers.each do |sticker|
        offer.user.inventory_items.find_or_create_by!(sticker: sticker) { |item| item.status = :missing }
      end

      evaluator.requested_stickers.each do |sticker|
        offer.user.inventory_items.find_or_create_by!(sticker: sticker) { |item| item.status = :duplicate }
      end
    end
  end
end

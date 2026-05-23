module StickerSwap
  class DevelopmentDemoSeed
    DEMO_GROUP_NAME = "Demo local de intercambios".freeze
    DEMO_PASSWORD = "password123".freeze
    DEMO_USERS = [
      { key: :lucia, email: "lucia.demo@stickerswap.local", username: "lucia_demo" },
      { key: :martin, email: "martin.demo@stickerswap.local", username: "martin_demo" },
      { key: :sofia, email: "sofia.demo@stickerswap.local", username: "sofia_demo" },
      { key: :diego, email: "diego.demo@stickerswap.local", username: "diego_demo" },
      { key: :noa, email: "noa.demo@stickerswap.local", username: "noa_demo" },
      { key: :pablo, email: "pablo.demo@stickerswap.local", username: "pablo_demo" }
    ].freeze
    STICKER_KEYS = %i[
      market_offered_one
      market_offered_two
      market_requested_one
      market_requested_two
      received_offered_one
      received_offered_two
      received_requested_one
      received_requested_two
      sent_offered_one
      sent_requested_one
      sent_requested_two
      counter_offered_one
      counter_offered_two
      counter_requested_one
      accepted_offered_one
      accepted_requested_one
    ].freeze

    def self.run!
      new.run!
    end

    def run!
      ensure_allowed_environment!

      ActiveRecord::Base.transaction do
        create_demo_users!
        create_demo_group!
        reset_demo_data!
        seed_demo_inventory!
        seed_demo_offers!
      end

      print_summary
    end

    private
      attr_reader :group, :stickers, :users

      def ensure_allowed_environment!
        return if Rails.env.development?

        raise "Este seed demo solo se puede ejecutar en development."
      end

      def create_demo_users!
        @users = DEMO_USERS.each_with_object({}) do |attributes, result|
          user = User.find_or_initialize_by(email: attributes.fetch(:email))
          user.username = attributes.fetch(:username)
          user.password = DEMO_PASSWORD
          user.password_confirmation = DEMO_PASSWORD
          user.receive_offer_notifications = false
          user.save!
          result[attributes.fetch(:key)] = user
        end
      end

      def create_demo_group!
        @group = Group.where(admin_user: users.fetch(:lucia), name: DEMO_GROUP_NAME).first_or_initialize
        group.registration_open = false
        group.save!

        users.each_value do |user|
          group.add_member!(user)
          user.reload.update!(active_group: group) if user.active_group != group
        end

        @stickers = build_sticker_map
      end

      def reset_demo_data!
        demo_user_ids = users.values.map(&:id)

        group.swap_offers.where(sender_id: demo_user_ids, receiver_id: demo_user_ids).delete_all
        users.each_value do |user|
          user.inventory_items.delete_all
        end
      end

      def seed_demo_inventory!
        assign_inventory!(
          users.fetch(:lucia),
          duplicates: {
            stickers.fetch(:market_offered_one) => 2,
            stickers.fetch(:market_offered_two) => 1,
            stickers.fetch(:received_requested_one) => 1,
            stickers.fetch(:received_requested_two) => 2,
            stickers.fetch(:sent_offered_one) => 1,
            stickers.fetch(:counter_requested_one) => 1,
            stickers.fetch(:accepted_offered_one) => 1
          },
          missing: [
            stickers.fetch(:market_requested_one),
            stickers.fetch(:market_requested_two),
            stickers.fetch(:received_offered_one),
            stickers.fetch(:received_offered_two),
            stickers.fetch(:sent_requested_one),
            stickers.fetch(:sent_requested_two),
            stickers.fetch(:counter_offered_one),
            stickers.fetch(:counter_offered_two),
            stickers.fetch(:accepted_requested_one)
          ]
        )

        assign_inventory!(
          users.fetch(:martin),
          duplicates: {
            stickers.fetch(:market_requested_one) => 1,
            stickers.fetch(:market_requested_two) => 2
          },
          missing: [ stickers.fetch(:market_offered_one), stickers.fetch(:market_offered_two) ]
        )

        assign_inventory!(
          users.fetch(:sofia),
          duplicates: {
            stickers.fetch(:received_offered_one) => 1,
            stickers.fetch(:received_offered_two) => 1
          },
          missing: [ stickers.fetch(:received_requested_one), stickers.fetch(:received_requested_two) ]
        )

        assign_inventory!(
          users.fetch(:diego),
          duplicates: {
            stickers.fetch(:sent_requested_one) => 1,
            stickers.fetch(:sent_requested_two) => 1
          },
          missing: [ stickers.fetch(:sent_offered_one) ]
        )

        assign_inventory!(
          users.fetch(:noa),
          duplicates: {
            stickers.fetch(:counter_offered_one) => 1,
            stickers.fetch(:counter_offered_two) => 1
          },
          missing: [ stickers.fetch(:counter_requested_one) ]
        )

        assign_inventory!(
          users.fetch(:pablo),
          duplicates: { stickers.fetch(:accepted_requested_one) => 1 },
          missing: [ stickers.fetch(:accepted_offered_one) ]
        )
      end

      def seed_demo_offers!
        create_offer!(
          sender: users.fetch(:sofia),
          receiver: users.fetch(:lucia),
          offered: [ stickers.fetch(:received_offered_one) ],
          requested: [ stickers.fetch(:received_requested_one) ]
        )

        create_offer!(
          sender: users.fetch(:lucia),
          receiver: users.fetch(:diego),
          offered: [ stickers.fetch(:sent_offered_one) ],
          requested: [ stickers.fetch(:sent_requested_one) ]
        )

        original_offer = create_offer!(
          sender: users.fetch(:lucia),
          receiver: users.fetch(:noa),
          offered: [ stickers.fetch(:counter_requested_one) ],
          requested: [ stickers.fetch(:counter_offered_one) ]
        )

        create_offer!(
          sender: users.fetch(:noa),
          receiver: users.fetch(:lucia),
          offered: [ stickers.fetch(:counter_offered_one), stickers.fetch(:counter_offered_two) ],
          requested: [ stickers.fetch(:counter_requested_one) ],
          countered_from: original_offer
        )
        original_offer.counter!

        accepted_offer = create_offer!(
          sender: users.fetch(:lucia),
          receiver: users.fetch(:pablo),
          offered: [ stickers.fetch(:accepted_offered_one) ],
          requested: [ stickers.fetch(:accepted_requested_one) ]
        )
        accepted_offer.accept!
      end

      def create_offer!(sender:, receiver:, offered:, requested:, countered_from: nil)
        SwapOffer.create!(
          group: group,
          sender: sender,
          receiver: receiver,
          offered_sticker_ids: offered.map(&:id),
          requested_sticker_ids: requested.map(&:id),
          countered_from: countered_from,
          status: :pending
        )
      end

      def assign_inventory!(user, duplicates:, missing:)
        duplicates.each do |sticker, quantity|
          user.inventory_items.create!(sticker: sticker, status: :duplicate, quantity: quantity)
        end

        missing.each do |sticker|
          user.inventory_items.create!(sticker: sticker, status: :missing, quantity: 1)
        end
      end

      def build_sticker_map
        selected_stickers = Sticker.catalog_order.limit(STICKER_KEYS.length).to_a
        if selected_stickers.length < STICKER_KEYS.length
          raise "No hay suficientes fichas cargadas para preparar el demo local."
        end

        STICKER_KEYS.zip(selected_stickers).to_h
      end

      def print_summary
        puts "Demo local listo."
        puts "Grupo: #{group.name}"
        puts "Ingresa con: #{users.fetch(:lucia).email} / #{DEMO_PASSWORD}"
        puts "Mercado listo con: #{users.fetch(:martin).username}"
        puts "Recibida pendiente de: #{users.fetch(:sofia).username}"
        puts "Enviada pendiente a: #{users.fetch(:diego).username}"
        puts "Contraoferta pendiente de: #{users.fetch(:noa).username}"
        puts "Aceptada con: #{users.fetch(:pablo).username}"
        puts ""
        puts "Codigos utiles para revisar el demo:"
        puts "- Mercado: ofreces #{stickers.fetch(:market_offered_one).code}, #{stickers.fetch(:market_offered_two).code} y solicitas #{stickers.fetch(:market_requested_one).code}, #{stickers.fetch(:market_requested_two).code}"
        puts "- Recibida: #{stickers.fetch(:received_offered_one).code} por #{stickers.fetch(:received_requested_one).code}"
        puts "- Contraoferta: #{stickers.fetch(:counter_offered_one).code}, #{stickers.fetch(:counter_offered_two).code} por #{stickers.fetch(:counter_requested_one).code}"
      end
  end
end

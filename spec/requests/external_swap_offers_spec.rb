require "rails_helper"

RSpec.describe "ExternalSwapOffers", type: :request do
  describe "GET /intercambios" do
    it "shows public proposals in the exchanges page" do
      user = create(:user)
      offered_sticker = create(:sticker, prefix: "ZZQA", number: 71_001, name: "Argentina")
      requested_sticker = create(:sticker, prefix: "ZZQB", number: 71_002, name: "Brasil")
      create(:external_swap_offer,
             user: user,
             offered_stickers: [ offered_sticker ],
             requested_stickers: [ requested_sticker ])

      sign_in_as(user)

      get swap_offers_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Propuestas públicas")
      expect(response.body).to include(ExternalSwapOffer::PRESENTIAL_LABEL)
      expect(response.body).to include("Enviada desde tu enlace público para un intercambio en persona.")
      expect(response.body).to include(offered_sticker.display_name)
      expect(response.body).to include(requested_sticker.display_name)
    end
  end

  describe "PATCH /intercambios-publicos/:id/aceptar" do
    it "accepts the public proposal and updates the current user inventory" do
      user = create(:user)
      offered_sticker = create(:sticker, prefix: "ZZQC", number: 71_011, name: "Argentina")
      requested_sticker = create(:sticker, prefix: "ZZQD", number: 71_012, name: "Brasil")

      create(:inventory_item, user: user, sticker: offered_sticker)
      duplicate_item = create(:inventory_item, :duplicate, user: user, sticker: requested_sticker, quantity: 2)
      offer = create(:external_swap_offer,
                     user: user,
                     offered_stickers: [ offered_sticker ],
                     requested_stickers: [ requested_sticker ])

      sign_in_as(user)

      patch accept_external_swap_offer_path(offer)

      expect(response).to redirect_to(swap_offers_path)
      expect(flash[:notice]).to eq("La propuesta pública fue aceptada y tu inventario se actualizó.")
      expect(offer.reload).to be_accepted
      expect(user.inventory_items.find_by(sticker: offered_sticker)).to be_nil
      expect(duplicate_item.reload.quantity).to eq(1)
    end
  end

  describe "PATCH /intercambios-publicos/:id/rechazar" do
    it "declines the public proposal" do
      user = create(:user)
      offer = create(:external_swap_offer, user: user)

      sign_in_as(user)

      patch decline_external_swap_offer_path(offer)

      expect(response).to redirect_to(swap_offers_path)
      expect(flash[:notice]).to eq("La propuesta pública fue rechazada.")
      expect(offer.reload).to be_declined
    end
  end
end

require "rails_helper"

RSpec.describe "PublicInventoryShares", type: :request do
  describe "POST /panel/importar-exportar/enlace-publico" do
    it "generates a public link and shows it with a QR in import/export" do
      user = create(:user)

      sign_in_as(user)

      post generate_public_inventory_share_path

      expect(response).to redirect_to(import_export_dashboard_path)
      follow_redirect!

      expect(user.reload.public_inventory_share_token).to be_present
      expect(response.body).to include("Enlace público")
      expect(response.body).to include(public_inventory_share_path(user.public_inventory_share_token))
      expect(response.body).to include("Copiar enlace")
      expect(response.body).to include("<svg")
    end
  end

  describe "GET /publico/:token" do
    it "renders the public comparison page without authentication" do
      user = create(:user)
      user.regenerate_public_inventory_share_token!

      get public_inventory_share_path(user.public_inventory_share_token)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Intercambiar con #{user.username}")
      expect(response.body).to include("Pega aquí la salida de figuritas.app")
      expect(response.body).to include("Pegar desde el portapapeles")
      expect(response.body).to include("Enviar")
    end
  end

  describe "POST /publico/:token/analizar" do
    it "shows the direct match and the proposal form" do
      user = create(:user)
      user.regenerate_public_inventory_share_token!
      missing_sticker = create(:sticker, prefix: "ZZQE", number: 71_021, name: "Argentina")
      duplicate_sticker = create(:sticker, prefix: "ZZQF", number: 71_022, name: "Brasil")

      create(:inventory_item, user: user, sticker: missing_sticker)
      create(:inventory_item, :duplicate, user: user, sticker: duplicate_sticker, quantity: 2)

      post analyze_public_inventory_share_path(user.public_inventory_share_token), params: {
        public_inventory_share: {
          text: <<~TEXT
            Figuritas App - Lista
            Me faltan
            ZZQF: 71022

            Repetidas
            ZZQE: 71021
          TEXT
        }
      }

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("Pega aquí la salida de figuritas.app")
      expect(response.body).to include("Resultado")
      expect(response.body).to include("Le puedes ofrecer")
      expect(response.body).to include("Puedes recibir")
      expect(response.body).to include("1 ficha")
      expect(response.body).to include("Las que ofrezco")
      expect(response.body).to include("Las que pido")
      expect(response.body).to include("Enviar propuesta")
      expect(response.body).to include(missing_sticker.display_name)
      expect(response.body).to include(duplicate_sticker.display_name)
    end
  end

  describe "POST /publico/:token/proponer" do
    it "creates a public swap offer without requiring an account" do
      user = create(:user)
      user.regenerate_public_inventory_share_token!
      missing_sticker = create(:sticker, prefix: "ZZQG", number: 71_031, name: "Argentina")
      duplicate_sticker = create(:sticker, prefix: "ZZQH", number: 71_032, name: "Brasil")

      create(:inventory_item, user: user, sticker: missing_sticker)
      create(:inventory_item, :duplicate, user: user, sticker: duplicate_sticker, quantity: 2)

      expect do
        post create_public_inventory_share_offer_path(user.public_inventory_share_token), params: {
          external_swap_offer: {
            text: <<~TEXT,
              Figuritas App - Lista
              Me faltan
              ZZQH: 71032

              Repetidas
              ZZQG: 71031
            TEXT
            offered_codes_text: missing_sticker.code,
            requested_codes_text: duplicate_sticker.code
          }
        }
      end.to change(ExternalSwapOffer, :count).by(1)

      expect(response).to redirect_to(public_inventory_share_path(user.public_inventory_share_token))

      offer = ExternalSwapOffer.order(:id).last
      expect(offer.user).to eq(user)
      expect(offer.sender_name).to eq(ExternalSwapOffer::PRESENTIAL_LABEL)
      expect(offer.sender_contact).to eq("")
      expect(offer.offered_sticker_ids).to eq([ missing_sticker.id ])
      expect(offer.requested_sticker_ids).to eq([ duplicate_sticker.id ])
    end
  end
end

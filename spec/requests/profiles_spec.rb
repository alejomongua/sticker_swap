require 'rails_helper'

RSpec.describe 'Profiles', type: :request do
  describe 'GET /perfil/edit' do
    it 'shows the offer notification preference and the dangerous zone actions' do
      user = create(:user, receive_offer_notifications: false)

      sign_in_as(user)

      get edit_profile_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('user_receive_offer_notifications')
      expect(response.body).to include('Recibir correos con propuestas de intercambio')
      expect(response.body).to include('Zona peligrosa')
      expect(response.body).to include('Borrar todas las faltantes')
      expect(response.body).to include('Borrar todas las repetidas')
      expect(response.body).to include('Marcar todas como faltantes')
      expect(response.body).to include('data-turbo-confirm="Se borrarán todos tus faltantes. Esta acción no se puede deshacer."')
    end
  end

  describe 'PATCH /perfil' do
    it 'updates the offer notification preference' do
      user = create(:user, receive_offer_notifications: false)

      sign_in_as(user)

      patch profile_path, params: {
        user: {
          username: user.username,
          email: user.email,
          receive_offer_notifications: '1',
          password: '',
          password_confirmation: ''
        }
      }

      expect(response).to redirect_to(edit_profile_path)
      expect(user.reload.receive_offer_notifications).to be(true)
    end
  end

  describe 'DELETE /perfil/faltantes' do
    it 'removes all missing items from the current user inventory' do
      user = create(:user)
      create(:inventory_item, user: user, sticker: create(:sticker, prefix: 'M', number: 1))
      create(:inventory_item, user: user, sticker: create(:sticker, prefix: 'M', number: 2))
      create(:inventory_item, :duplicate, user: user, sticker: create(:sticker, prefix: 'M', number: 3), quantity: 2)

      sign_in_as(user)

      expect do
        delete destroy_missing_inventory_profile_path
      end.to change { user.reload.inventory_items.missing.count }.from(2).to(0)

      expect(response).to redirect_to(edit_profile_path)
      expect(user.reload.inventory_items.duplicate.count).to eq(1)
    end
  end

  describe 'DELETE /perfil/repetidas' do
    it 'removes all duplicate items from the current user inventory' do
      user = create(:user)
      create(:inventory_item, user: user, sticker: create(:sticker, prefix: 'R', number: 1))
      create(:inventory_item, :duplicate, user: user, sticker: create(:sticker, prefix: 'R', number: 2), quantity: 2)
      create(:inventory_item, :duplicate, user: user, sticker: create(:sticker, prefix: 'R', number: 3), quantity: 4)

      sign_in_as(user)

      expect do
        delete destroy_duplicate_inventory_profile_path
      end.to change { user.reload.inventory_items.duplicate.count }.from(2).to(0)

      expect(response).to redirect_to(edit_profile_path)
      expect(user.reload.inventory_items.missing.count).to eq(1)
    end
  end

  describe 'PATCH /perfil/marcar_todo_como_faltante' do
    it 'marks every inventory item as missing' do
      user = create(:user)
      missing_item = create(:inventory_item, user: user, sticker: create(:sticker, prefix: 'F', number: 1))
      duplicate_item = create(:inventory_item, :duplicate, user: user, sticker: create(:sticker, prefix: 'F', number: 2), quantity: 4)

      sign_in_as(user)

      patch mark_all_inventory_missing_profile_path

      expect(response).to redirect_to(edit_profile_path)
      expect(user.reload.inventory_items.duplicate.count).to eq(0)
      expect(user.inventory_items.missing.count).to eq(2)
      expect(missing_item.reload).to be_missing
      expect(duplicate_item.reload).to be_missing
      expect(duplicate_item.quantity).to eq(1)
    end
  end
end

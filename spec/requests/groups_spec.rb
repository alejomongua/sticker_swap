require 'rails_helper'

RSpec.describe 'Groups', type: :request do
  describe 'GET /grupos' do
    it 'shows the active group podium ordered by fewer missing stickers first' do
      admin = create(:user, create_default_group: false, username: 'admin podio')
      member_fast = create(:user, create_default_group: false, username: 'ana podio')
      member_mid = create(:user, create_default_group: false, username: 'beto podio')
      member_slow = create(:user, create_default_group: false, username: 'carla podio')
      group = create(:group, admin_user: admin, name: 'Liga del barrio')

      group.add_member!(member_fast)
      group.add_member!(member_mid)
      group.add_member!(member_slow)

      stickers = [
        create(:sticker, prefix: 'POD', number: 1, name: 'Podio 1', group_name: 'Podio'),
        create(:sticker, prefix: 'POD', number: 2, name: 'Podio 2', group_name: 'Podio'),
        create(:sticker, prefix: 'POD', number: 3, name: 'Podio 3', group_name: 'Podio'),
        create(:sticker, prefix: 'POD', number: 4, name: 'Podio 4', group_name: 'Podio')
      ]

      create(:inventory_item, user: member_fast, sticker: stickers[0])

      create(:inventory_item, user: member_mid, sticker: stickers[0])
      create(:inventory_item, user: member_mid, sticker: stickers[1])

      create(:inventory_item, user: member_slow, sticker: stickers[0])
      create(:inventory_item, user: member_slow, sticker: stickers[1])
      create(:inventory_item, user: member_slow, sticker: stickers[2])

      catalog_count = Sticker.count
      percentage_for = lambda do |missing_count|
        format("%.1f%%", ((catalog_count - missing_count).to_f / catalog_count * 100).round(1))
      end

      sign_in_as(member_fast)

      get groups_path

      document = Nokogiri::HTML.parse(response.body)
      podium_names = document.css('#group-progress-podium li [data-member-name]').map { |node| node.text.strip }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Podio de avance de Liga del barrio')
      expect(response.body).to include(percentage_for.call(1))
      expect(response.body).to include(percentage_for.call(2))
      expect(response.body).to include(percentage_for.call(3))
      expect(podium_names).to eq([ member_fast.username, member_mid.username, member_slow.username, admin.username ])
      expect(response.body).to include('Este integrante todavía no tiene faltantes cargadas')
    end
  end

  describe 'POST /grupos/unirse' do
    it 'adds the user to another group and switches the active group' do
      user = create(:user)
      target_group = create(:group, admin_user: create(:user, create_default_group: false), invitation_code: 'OFICINA2026')

      sign_in_as(user)

      post join_groups_path, params: { group: { invitation_code: 'oficina-2026' } }

      expect(response).to redirect_to(groups_path)
      expect(user.reload.active_group).to eq(target_group)
      expect(target_group.users).to include(user)
    end
  end

  describe 'admin actions' do
    it 'lets the admin close registration, regenerate the invitation code, and remove members' do
      admin = create(:user, create_default_group: false)
      member = create(:user, create_default_group: false)
      group = create(:group, admin_user: admin, invitation_code: 'OFICINA2026')

      group.add_member!(member)
      sign_in_as(admin)

      patch group_path(group), params: { group: { registration_open: '0' } }

      expect(response).to redirect_to(groups_path)
      expect(group.reload).not_to be_registration_open

      old_code = group.invitation_code

      post regenerate_invitation_code_group_path(group)

      expect(response).to redirect_to(groups_path)
      expect(group.reload.invitation_code).not_to eq(old_code)

      membership = group.group_memberships.find_by!(user: member)

      expect do
        delete group_group_membership_path(group, membership)
      end.to change { group.reload.users.count }.by(-1)
    end

    it 'rejects member management from non-admin users' do
      admin = create(:user, create_default_group: false)
      member = create(:user, create_default_group: false)
      other_member = create(:user, create_default_group: false)
      group = create(:group, admin_user: admin)

      group.add_member!(member)
      group.add_member!(other_member)
      sign_in_as(member)

      delete group_group_membership_path(group, group.group_memberships.find_by!(user: other_member))

      expect(response).to redirect_to(groups_path)
      expect(flash[:alert]).to include('Solo el administrador puede gestionar este grupo.')
      expect(group.reload.users).to include(other_member)
    end
  end
end

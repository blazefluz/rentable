require 'rails_helper'

RSpec.describe StaffRole, type: :model do
  subject(:staff_role) { build(:staff_role) }

  describe 'associations' do
    it { should belong_to(:company) }
    it { should belong_to(:booking) }
    it { should have_many(:staff_applications).dependent(:destroy) }
    it { should have_many(:staff_assignments).dependent(:destroy) }
    it { should have_many(:assigned_users).through(:staff_assignments).source(:user) }
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_numericality_of(:required_count).is_greater_than(0).only_integer }
  end

  describe 'enums' do
    it { should define_enum_for(:status).with_values(vacant: 0, partially_filled: 1, filled: 2, closed: 3) }
  end

  describe 'scopes' do
    let!(:company) { create(:company) }
    let!(:booking) { create(:booking, company: company) }
    let!(:active_role) { create(:staff_role, company: company, booking: booking, deleted: false) }
    let!(:deleted_role) { create(:staff_role, company: company, booking: booking, deleted: true) }

    describe '.active' do
      it 'returns non-deleted records' do
        expect(StaffRole.active).to include(active_role)
        expect(StaffRole.active).not_to include(deleted_role)
      end
    end

    describe '.vacant_roles' do
      let!(:vacant_role) { create(:staff_role, company: company, booking: booking, status: :vacant, filled_count: 0) }
      let!(:filled_role) { create(:staff_role, :filled, company: company, booking: booking) }

      it 'returns only vacant and partially_filled roles' do
        expect(StaffRole.vacant_roles).to include(vacant_role)
        expect(StaffRole.vacant_roles).not_to include(filled_role)
      end
    end
  end

  describe '#vacancy_count' do
    it 'returns the difference between required and filled counts' do
      staff_role.required_count = 5
      staff_role.filled_count = 2
      expect(staff_role.vacancy_count).to eq(3)
    end
  end

  describe '#has_vacancies?' do
    it 'returns true when filled_count is less than required_count' do
      staff_role.required_count = 3
      staff_role.filled_count = 1
      expect(staff_role.has_vacancies?).to be true
    end

    it 'returns false when filled_count equals required_count' do
      staff_role.required_count = 2
      staff_role.filled_count = 2
      expect(staff_role.has_vacancies?).to be false
    end
  end

  describe '#soft_delete!' do
    it 'marks the role as deleted' do
      staff_role.save!
      staff_role.soft_delete!
      expect(staff_role.reload.deleted).to be true
    end
  end

  describe 'update_status callback' do
    context 'when filled_count is 0' do
      it 'sets status to vacant' do
        staff_role.required_count = 2
        staff_role.filled_count = 0
        staff_role.save!
        expect(staff_role.status).to eq('vacant')
      end
    end

    context 'when filled_count is between 0 and required_count' do
      it 'sets status to partially_filled' do
        staff_role.required_count = 3
        staff_role.filled_count = 1
        staff_role.save!
        expect(staff_role.status).to eq('partially_filled')
      end
    end

    context 'when filled_count equals required_count' do
      it 'sets status to filled' do
        staff_role.required_count = 2
        staff_role.filled_count = 2
        staff_role.save!
        expect(staff_role.status).to eq('filled')
      end
    end
  end
end

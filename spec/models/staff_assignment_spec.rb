require 'rails_helper'

RSpec.describe StaffAssignment, type: :model do
  describe 'associations' do
    it { should belong_to(:staff_role) }
    it { should belong_to(:user) }
    it { should belong_to(:booking) }
  end

  describe 'validations' do
    it { should validate_presence_of(:user_id) }
    it { should validate_presence_of(:staff_role_id) }
    it { should validate_presence_of(:booking_id) }

    context 'uniqueness of active assignments' do
      let!(:company) { create(:company) }
      let!(:booking) { create(:booking, company: company) }
      let!(:role) { create(:staff_role, company: company, booking: booking) }
      let!(:user) { create(:user, company: company) }
      let!(:existing) { create(:staff_assignment, staff_role: role, user: user, booking: booking) }

      it 'rejects duplicate active assignment for same user/role/booking' do
        duplicate = build(:staff_assignment, staff_role: role, user: user, booking: booking)
        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:user_id]).to be_present
      end

      it 'allows a new assignment when previous one is soft deleted' do
        existing.update!(deleted: true)
        new_assignment = build(:staff_assignment, staff_role: role, user: user, booking: booking)
        expect(new_assignment).to be_valid
      end
    end
  end

  describe 'enums' do
    it { should define_enum_for(:status).with_values(assigned: 0, confirmed: 1, in_progress: 2, completed: 3, cancelled: 4) }
  end

  describe 'counter callbacks' do
    let!(:company) { create(:company) }
    let!(:booking) { create(:booking, company: company) }
    let!(:role) { create(:staff_role, company: company, booking: booking, required_count: 3, filled_count: 0) }
    let!(:user) { create(:user, company: company) }

    it 'increments filled_count on create' do
      create(:staff_assignment, staff_role: role, user: user, booking: booking)
      expect(role.reload.filled_count).to eq(1)
    end

    it 'decrements filled_count on soft delete' do
      assignment = create(:staff_assignment, staff_role: role, user: user, booking: booking)
      expect(role.reload.filled_count).to eq(1)
      assignment.update!(deleted: true)
      expect(role.reload.filled_count).to eq(0)
    end
  end

  describe 'status transitions' do
    let!(:company) { create(:company) }
    let!(:booking) { create(:booking, company: company) }
    let!(:role) { create(:staff_role, company: company, booking: booking) }
    let!(:user) { create(:user, company: company) }
    let!(:assignment) { create(:staff_assignment, staff_role: role, user: user, booking: booking) }

    describe '#confirm!' do
      it 'transitions to confirmed' do
        assignment.confirm!
        expect(assignment.reload.status).to eq('confirmed')
      end
    end

    describe '#start!' do
      it 'transitions to in_progress' do
        assignment.start!
        expect(assignment.reload.status).to eq('in_progress')
      end
    end

    describe '#complete!' do
      it 'transitions to completed' do
        assignment.complete!
        expect(assignment.reload.status).to eq('completed')
      end
    end

    describe '#cancel!' do
      it 'transitions to cancelled' do
        assignment.cancel!
        expect(assignment.reload.status).to eq('cancelled')
      end
    end
  end

  describe '#soft_delete!' do
    let!(:company) { create(:company) }
    let!(:booking) { create(:booking, company: company) }
    let!(:role) { create(:staff_role, company: company, booking: booking) }
    let!(:user) { create(:user, company: company) }
    let!(:assignment) { create(:staff_assignment, staff_role: role, user: user, booking: booking) }

    it 'marks the assignment as deleted' do
      assignment.soft_delete!
      expect(assignment.reload.deleted).to be true
    end
  end
end

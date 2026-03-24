require 'rails_helper'

RSpec.describe StaffApplication, type: :model do
  describe 'associations' do
    it { should belong_to(:staff_role) }
    it { should belong_to(:user) }
    it { should belong_to(:reviewer).class_name('User').optional }
  end

  describe 'validations' do
    it { should validate_presence_of(:user_id) }
    it { should validate_presence_of(:staff_role_id) }

    context 'uniqueness of user per staff_role' do
      let!(:company) { create(:company) }
      let!(:booking) { create(:booking, company: company) }
      let!(:role) { create(:staff_role, company: company, booking: booking) }
      let!(:user) { create(:user, company: company) }
      let!(:existing_application) { create(:staff_application, staff_role: role, user: user) }

      it 'rejects a second application from the same user for the same role' do
        duplicate = build(:staff_application, staff_role: role, user: user)
        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:user_id]).to include('has already applied for this role')
      end
    end
  end

  describe 'enums' do
    it { should define_enum_for(:status).with_values(pending: 0, under_review: 1, approved: 2, rejected: 3, withdrawn: 4) }
  end

  describe '#approve!' do
    let!(:company) { create(:company) }
    let!(:booking) { create(:booking, company: company) }
    let!(:role) { create(:staff_role, company: company, booking: booking) }
    let!(:applicant) { create(:user, company: company) }
    let!(:reviewer) { create(:user, :admin, company: company) }
    let!(:application) { create(:staff_application, staff_role: role, user: applicant) }

    it 'transitions status to approved' do
      application.approve!(reviewer: reviewer)
      expect(application.reload.status).to eq('approved')
    end

    it 'sets reviewed_at timestamp' do
      application.approve!(reviewer: reviewer)
      expect(application.reload.reviewed_at).to be_present
    end

    it 'sets the reviewer' do
      application.approve!(reviewer: reviewer)
      expect(application.reload.reviewer).to eq(reviewer)
    end
  end

  describe '#reject!' do
    let!(:company) { create(:company) }
    let!(:booking) { create(:booking, company: company) }
    let!(:role) { create(:staff_role, company: company, booking: booking) }
    let!(:applicant) { create(:user, company: company) }
    let!(:reviewer) { create(:user, :admin, company: company) }
    let!(:application) { create(:staff_application, staff_role: role, user: applicant) }

    it 'transitions status to rejected' do
      application.reject!(reviewer: reviewer)
      expect(application.reload.status).to eq('rejected')
    end

    it 'stores the rejection reason in notes when provided' do
      application.reject!(reviewer: reviewer, reason: 'Not qualified')
      expect(application.reload.notes).to eq('Not qualified')
    end

    it 'retains existing notes when no reason is given' do
      application.update!(notes: 'Original notes')
      application.reject!(reviewer: reviewer)
      expect(application.reload.notes).to eq('Original notes')
    end
  end

  describe '#withdraw!' do
    let!(:company) { create(:company) }
    let!(:booking) { create(:booking, company: company) }
    let!(:role) { create(:staff_role, company: company, booking: booking) }
    let!(:applicant) { create(:user, company: company) }
    let!(:application) { create(:staff_application, staff_role: role, user: applicant) }

    it 'transitions status to withdrawn' do
      application.withdraw!
      expect(application.reload.status).to eq('withdrawn')
    end
  end

  describe '#soft_delete!' do
    let!(:company) { create(:company) }
    let!(:booking) { create(:booking, company: company) }
    let!(:role) { create(:staff_role, company: company, booking: booking) }
    let!(:applicant) { create(:user, company: company) }
    let!(:application) { create(:staff_application, staff_role: role, user: applicant) }

    it 'marks the application as deleted' do
      application.soft_delete!
      expect(application.reload.deleted).to be true
    end
  end
end

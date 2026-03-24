require 'rails_helper'

RSpec.describe PricingStructure, type: :model do
  let(:company) { create(:company) }

  subject do
    described_class.new(
      name: 'Standard Rental Structure',
      company: company,
      active: true
    )
  end

  describe 'associations' do
    it { should belong_to(:company) }
    it { should have_many(:pricing_tiers).dependent(:destroy) }
    it { should have_many(:products).dependent(:nullify) }
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:name).scoped_to(:company_id) }
  end

  describe 'scopes' do
    let!(:active_structure) { create(:pricing_structure, company: company, active: true) }
    let!(:inactive_structure) { create(:pricing_structure, company: company, active: false) }
    let!(:deleted_structure) { create(:pricing_structure, company: company, deleted_at: 1.day.ago) }

    it 'returns only active structures' do
      expect(PricingStructure.active).to include(active_structure)
      expect(PricingStructure.active).not_to include(inactive_structure)
      expect(PricingStructure.active).not_to include(deleted_structure)
    end

    it 'returns only deleted structures' do
      expect(PricingStructure.deleted).to include(deleted_structure)
      expect(PricingStructure.deleted).not_to include(active_structure)
    end
  end

  describe '#soft_delete' do
    it 'marks structure as deleted and inactive' do
      structure = create(:pricing_structure, company: company)
      structure.soft_delete

      expect(structure.deleted_at).to be_present
      expect(structure.active).to be false
    end
  end

  describe '#restore' do
    it 'unmarks structure as deleted and sets active' do
      structure = create(:pricing_structure, company: company, deleted_at: 1.day.ago, active: false)
      structure.restore

      expect(structure.deleted_at).to be_nil
      expect(structure.active).to be true
    end
  end

  describe '#tier_for_duration' do
    let!(:structure) { create(:pricing_structure, company: company) }
    let!(:tier_1day) { create(:pricing_tier, pricing_structure: structure, min_duration: 1, max_duration: 1, position: 0) }
    let!(:tier_2_3days) { create(:pricing_tier, pricing_structure: structure, min_duration: 2, max_duration: 3, position: 1) }
    let!(:tier_4plus) { create(:pricing_tier, pricing_structure: structure, min_duration: 4, max_duration: nil, position: 2) }

    it 'finds correct tier for 1 day' do
      expect(structure.tier_for_duration(1)).to eq(tier_1day)
    end

    it 'finds correct tier for 2 days' do
      expect(structure.tier_for_duration(2)).to eq(tier_2_3days)
    end

    it 'finds correct tier for 3 days' do
      expect(structure.tier_for_duration(3)).to eq(tier_2_3days)
    end

    it 'finds correct tier for 4+ days' do
      expect(structure.tier_for_duration(4)).to eq(tier_4plus)
      expect(structure.tier_for_duration(10)).to eq(tier_4plus)
    end
  end

  describe '#calculate_price' do
    let!(:structure) { create(:pricing_structure, company: company) }
    let!(:tier) do
      create(:pricing_tier,
        pricing_structure: structure,
        min_duration: 1,
        max_duration: 3,
        price_multiplier: BigDecimal('0.9'),
        position: 0
      )
    end

    it 'calculates price using tier multiplier' do
      base_price_cents = 10000 # $100/day
      days = 2

      result = structure.calculate_price(base_price_cents, days)
      # 10000 * 0.9 = 9000 per day, * 2 days = 18000 cents = $180
      expect(result.cents).to eq(18000)
    end
  end
end

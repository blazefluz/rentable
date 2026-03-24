require 'rails_helper'

RSpec.describe PricingTier, type: :model do
  let(:company) { create(:company) }
  let(:structure) { create(:pricing_structure, company: company) }

  subject do
    described_class.new(
      pricing_structure: structure,
      min_duration: 1,
      max_duration: 3,
      duration_unit: :day,
      price_multiplier: BigDecimal('0.9'),
      position: 0
    )
  end

  describe 'associations' do
    it { should belong_to(:pricing_structure) }
  end

  describe 'validations' do
    it { should validate_presence_of(:duration_unit) }
    it { should validate_presence_of(:position) }

    it 'validates min_duration is present and greater than 0' do
      tier = build(:pricing_tier, min_duration: nil)
      expect(tier).not_to be_valid
      expect(tier.errors[:min_duration]).to be_present

      tier = build(:pricing_tier, min_duration: 0)
      expect(tier).not_to be_valid
      expect(tier.errors[:min_duration]).to be_present
    end

    it 'validates max_duration is >= min_duration' do
      tier = build(:pricing_tier, min_duration: 5, max_duration: 3)
      expect(tier).not_to be_valid
      expect(tier.errors[:max_duration]).to be_present
    end

    it 'requires either price_per_unit_cents or price_multiplier' do
      tier = build(:pricing_tier, price_per_unit_cents: nil, price_multiplier: nil)
      expect(tier).not_to be_valid
      expect(tier.errors[:base]).to include('Must specify either price_per_unit_cents or price_multiplier')
    end
  end

  describe 'enums' do
    it { should define_enum_for(:duration_unit).with_values(hour: 0, day: 1, week: 2, month: 3) }
  end

  describe '#matches_duration?' do
    let!(:tier_1_3days) { create(:pricing_tier, min_duration: 1, max_duration: 3) }
    let!(:tier_4plus) { create(:pricing_tier, min_duration: 4, max_duration: nil) }

    it 'matches when duration is within range' do
      expect(tier_1_3days.matches_duration?(2)).to be true
      expect(tier_1_3days.matches_duration?(3)).to be true
    end

    it 'does not match when duration is below min' do
      expect(tier_1_3days.matches_duration?(0)).to be false
    end

    it 'does not match when duration is above max' do
      expect(tier_1_3days.matches_duration?(4)).to be false
    end

    it 'matches any duration >= min when max is nil' do
      expect(tier_4plus.matches_duration?(4)).to be true
      expect(tier_4plus.matches_duration?(100)).to be true
    end
  end

  describe '#calculate_price with price_multiplier' do
    let!(:tier) do
      create(:pricing_tier,
        min_duration: 1,
        max_duration: 3,
        duration_unit: :day,
        price_multiplier: BigDecimal('0.9'),
        price_per_unit_cents: nil
      )
    end

    it 'applies multiplier to base price' do
      base_price_cents = 10000 # $100/day
      days = 2

      result = tier.calculate_price(base_price_cents, days)
      # 10000 * 0.9 = 9000 per day, * 2 days = 18000 cents
      expect(result.cents).to eq(18000)
    end
  end

  describe '#calculate_price with price_per_unit_cents' do
    let!(:tier) do
      create(:pricing_tier,
        min_duration: 1,
        max_duration: 3,
        duration_unit: :day,
        price_per_unit_cents: 8000, # $80/day fixed
        price_multiplier: nil
      )
    end

    it 'uses fixed price per unit' do
      base_price_cents = 10000 # Base price ignored
      days = 2

      result = tier.calculate_price(base_price_cents, days)
      # 8000 per day * 2 days = 16000 cents
      expect(result.cents).to eq(16000)
    end
  end

  describe '#calculate_price with weekly pricing' do
    let!(:tier) do
      create(:pricing_tier,
        min_duration: 8,
        max_duration: nil,
        duration_unit: :week,
        price_per_unit_cents: 50000 # $500/week
      )
    end

    it 'calculates price per week' do
      base_price_cents = 10000
      days = 14 # 2 weeks

      result = tier.calculate_price(base_price_cents, days)
      # 14 days / 7 = 2 weeks, 50000 * 2 = 100000 cents
      expect(result.cents).to eq(100000)
    end
  end

  describe '#calculate_price with monthly pricing' do
    let!(:tier) do
      create(:pricing_tier,
        min_duration: 30,
        max_duration: nil,
        duration_unit: :month,
        price_per_unit_cents: 200000 # $2000/month
      )
    end

    it 'calculates price per month' do
      base_price_cents = 10000
      days = 60 # 2 months

      result = tier.calculate_price(base_price_cents, days)
      # 60 days / 30 = 2 months, 200000 * 2 = 400000 cents
      expect(result.cents).to eq(400000)
    end
  end
end

require 'rails_helper'

RSpec.describe Product, 'pricing tiers integration', type: :model do
  let(:company) { create(:company) }

  describe '#calculate_rental_price with pricing structure' do
    let!(:structure) { create(:pricing_structure, company: company) }
    let!(:tier_1day) do
      create(:pricing_tier,
        pricing_structure: structure,
        min_duration: 1,
        max_duration: 1,
        duration_unit: :day,
        price_multiplier: BigDecimal('1.0'), # Full price
        position: 0
      )
    end
    let!(:tier_2_3days) do
      create(:pricing_tier,
        pricing_structure: structure,
        min_duration: 2,
        max_duration: 3,
        duration_unit: :day,
        price_multiplier: BigDecimal('0.9'), # 10% off
        position: 1
      )
    end
    let!(:tier_4plus) do
      create(:pricing_tier,
        pricing_structure: structure,
        min_duration: 4,
        max_duration: nil,
        duration_unit: :day,
        price_multiplier: BigDecimal('0.8'), # 20% off
        position: 2
      )
    end

    let!(:product) do
      create(:product,
        company: company,
        pricing_structure: structure,
        daily_price_cents: 10000, # $100/day base price
        item_type: :rental
      )
    end

    it 'uses tier 1 pricing for 1 day rental' do
      price = product.calculate_rental_price(Date.today, Date.today, 1)
      # 1 day * $100 * 1.0 = $100 = 10000 cents
      expect(price).to eq(10000)
    end

    it 'uses tier 2 pricing for 2 day rental' do
      price = product.calculate_rental_price(Date.today, Date.today + 1.day, 1)
      # 2 days * $100 * 0.9 = $180 = 18000 cents
      expect(price).to eq(18000)
    end

    it 'uses tier 2 pricing for 3 day rental' do
      price = product.calculate_rental_price(Date.today, Date.today + 2.days, 1)
      # 3 days * $100 * 0.9 = $270 = 27000 cents
      expect(price).to eq(27000)
    end

    it 'uses tier 3 pricing for 4+ day rental' do
      price = product.calculate_rental_price(Date.today, Date.today + 3.days, 1)
      # 4 days * $100 * 0.8 = $320 = 32000 cents
      expect(price).to eq(32000)
    end

    it 'uses tier 3 pricing for 10 day rental' do
      price = product.calculate_rental_price(Date.today, Date.today + 9.days, 1)
      # 10 days * $100 * 0.8 = $800 = 80000 cents
      expect(price).to eq(80000)
    end

    it 'applies quantity multiplier' do
      price = product.calculate_rental_price(Date.today, Date.today + 1.day, 2)
      # 2 days * $100 * 0.9 * 2 qty = $360 = 36000 cents
      expect(price).to eq(36000)
    end
  end

  describe '#calculate_rental_price without pricing structure' do
    let!(:product) do
      create(:product,
        company: company,
        pricing_structure: nil,
        daily_price_cents: 10000,
        weekly_price_cents: 60000,
        item_type: :rental
      )
    end

    it 'falls back to standard daily pricing for short rentals' do
      price = product.calculate_rental_price(Date.today, Date.today + 1.day, 1)
      # 2 days * $100 = $200 = 20000 cents
      expect(price).to eq(20000)
    end

    it 'uses weekly pricing for 7+ day rentals' do
      price = product.calculate_rental_price(Date.today, Date.today + 6.days, 1)
      # 1 week = $600 = 60000 cents
      expect(price).to eq(60000)
    end
  end

  describe '#calculate_rental_price with monthly and hourly pricing' do
    let!(:product) do
      create(:product,
        company: company,
        pricing_structure: nil,
        daily_price_cents: 10000,
        weekly_price_cents: 60000,
        monthly_price_cents: 200000,
        hourly_price_cents: 2000,
        item_type: :rental
      )
    end

    it 'uses monthly pricing for 30+ day rentals' do
      price = product.calculate_rental_price(Date.today, Date.today + 29.days, 1)
      # 1 month = $2000 = 200000 cents
      expect(price).to eq(200000)
    end

    it 'combines monthly and daily pricing' do
      price = product.calculate_rental_price(Date.today, Date.today + 32.days, 1)
      # 1 month + 3 days = $2000 + $300 = 230000 cents
      expect(price).to eq(230000)
    end
  end

  describe 'pricing priority' do
    let!(:structure) { create(:pricing_structure, company: company) }
    let!(:tier) do
      create(:pricing_tier,
        pricing_structure: structure,
        min_duration: 1,
        max_duration: nil,
        price_multiplier: BigDecimal('0.5'), # 50% off via tiers
        position: 0
      )
    end

    let!(:product) do
      create(:product,
        company: company,
        pricing_structure: structure,
        daily_price_cents: 10000,
        weekly_price_cents: 60000,
        monthly_price_cents: 200000,
        item_type: :rental
      )
    end

    it 'prioritizes pricing structure over monthly/weekly pricing' do
      # 30 days would normally use monthly pricing ($2000)
      # But pricing structure takes priority: 30 days * $100 * 0.5 = $1500
      price = product.calculate_rental_price(Date.today, Date.today + 29.days, 1)
      expect(price).to eq(150000) # $1500
    end
  end
end

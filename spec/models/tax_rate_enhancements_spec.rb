require 'rails_helper'

RSpec.describe TaxRate, type: :model do
  let(:company) { create(:company) }

  before do
    ActsAsTenant.current_tenant = company
  end

  describe 'associations' do
    it { should have_many(:products).dependent(:nullify) }
    it { should have_many(:clients).dependent(:nullify) }
    it { should have_many(:component_tax_rates).class_name('TaxRate').with_foreign_key(:parent_tax_rate_id) }
    it { should belong_to(:parent_tax_rate).class_name('TaxRate').optional }
  end

  describe 'enums' do
    it { should define_enum_for(:application_method).with_values(add_to: 0, compound: 1, replace: 2) }
    it { should define_enum_for(:tax_type).with_values(sales_tax: 0, vat: 1, gst: 2, hst: 3, service_tax: 4, luxury_tax: 5, environmental: 6) }
  end

  describe 'scopes' do
    let!(:default_product_rate) { create(:tax_rate, company: company, is_product_default: true) }
    let!(:default_customer_rate) { create(:tax_rate, company: company, is_customer_default: true) }
    let!(:regular_rate) { create(:tax_rate, company: company) }

    describe '.default_product_rates' do
      it 'returns only product default rates' do
        expect(TaxRate.default_product_rates).to contain_exactly(default_product_rate)
      end
    end

    describe '.default_customer_rates' do
      it 'returns only customer default rates' do
        expect(TaxRate.default_customer_rates).to contain_exactly(default_customer_rate)
      end
    end

    describe '.defaults' do
      it 'returns all default rates' do
        result = TaxRate.defaults
        expect(result).to include(default_product_rate, default_customer_rate)
        expect(result).not_to include(regular_rate)
      end
    end
  end

  describe '.default_product_rate' do
    it 'returns the active default product rate' do
      rate = create(:tax_rate, company: company, is_product_default: true, active: true)
      expect(TaxRate.default_product_rate).to eq(rate)
    end

    it 'returns nil if no active default' do
      create(:tax_rate, company: company, is_product_default: true, active: false)
      expect(TaxRate.default_product_rate).to be_nil
    end
  end

  describe '.default_customer_rate' do
    it 'returns the active default customer rate' do
      rate = create(:tax_rate, company: company, is_customer_default: true, active: true)
      expect(TaxRate.default_customer_rate).to eq(rate)
    end
  end

  describe '#set_as_product_default!' do
    let(:rate1) { create(:tax_rate, company: company, is_product_default: true) }
    let(:rate2) { create(:tax_rate, company: company, is_product_default: false) }

    it 'sets the rate as product default' do
      rate2.set_as_product_default!
      expect(rate2.reload.is_product_default).to be true
      expect(rate2.is_default).to be true
    end

    it 'removes default from other rates' do
      rate1 # create it first
      rate2.set_as_product_default!
      expect(rate1.reload.is_product_default).to be false
    end
  end

  describe '#set_as_customer_default!' do
    let(:rate1) { create(:tax_rate, company: company, is_customer_default: true) }
    let(:rate2) { create(:tax_rate, company: company, is_customer_default: false) }

    it 'sets the rate as customer default' do
      rate2.set_as_customer_default!
      expect(rate2.reload.is_customer_default).to be true
      expect(rate2.is_default).to be true
    end

    it 'removes default from other rates' do
      rate1 # create it first
      rate2.set_as_customer_default!
      expect(rate1.reload.is_customer_default).to be false
    end
  end

  describe 'application methods' do
    let(:rate) { create(:tax_rate, company: company, rate: 0.10, application_method: :add_to) }

    it 'supports add_to method' do
      expect(rate.application_method_add_to?).to be true
    end

    it 'supports compound method' do
      rate.update(application_method: :compound)
      expect(rate.application_method_compound?).to be true
    end

    it 'supports replace method' do
      rate.update(application_method: :replace)
      expect(rate.application_method_replace?).to be true
    end
  end

  describe 'composite taxes' do
    let(:composite_rate) { create(:tax_rate, company: company, component_type: :composite, rate: 0) }
    let(:state_tax) { create(:tax_rate, company: company, component_type: :state_tax, rate: 0.05, parent_tax_rate: composite_rate) }
    let(:county_tax) { create(:tax_rate, company: company, component_type: :county_tax, rate: 0.02, parent_tax_rate: composite_rate) }
    let(:city_tax) { create(:tax_rate, company: company, component_type: :city_tax, rate: 0.01, parent_tax_rate: composite_rate) }

    before do
      state_tax
      county_tax
      city_tax
    end

    describe '#composite?' do
      it 'returns true for composite rates' do
        expect(composite_rate.composite?).to be true
      end

      it 'returns false for component rates' do
        expect(state_tax.composite?).to be false
      end
    end

    describe '#calculate_total_with_components' do
      it 'sums all component taxes' do
        total = composite_rate.calculate_total_with_components(10000, 'USD')
        # 5% + 2% + 1% = 8% of $100 = $8
        expect(total).to eq(800)
      end
    end

    describe '#tax_breakdown' do
      it 'provides detailed breakdown of composite taxes' do
        breakdown = composite_rate.tax_breakdown(10000, 'USD')

        expect(breakdown[:composite]).to be true
        expect(breakdown[:total_cents]).to eq(800)
        expect(breakdown[:components].length).to eq(3)
      end
    end
  end
end

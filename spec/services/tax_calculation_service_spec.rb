require 'rails_helper'

RSpec.describe TaxCalculationService, type: :service do
  let(:company) { create(:company) }
  let(:client) { create(:client, company: company) }
  let(:booking) { create(:booking, client: client, company: company, start_date: Date.today, end_date: Date.today) }

  before do
    ActsAsTenant.current_tenant = company
  end

  describe '#calculate' do
    context 'when client is tax exempt' do
      before do
        client.mark_tax_exempt!(reason: 'Non-profit organization')
      end

      it 'returns zero tax' do
        result = described_class.new(booking).calculate

        expect(result.success?).to be true
        expect(result.total_tax_cents).to eq(0)
        expect(result.tax_exempt).to be true
      end
    end

    context 'with product taxes only' do
      let(:product) { create(:product, company: company, daily_price_cents: 10000) }
      let(:tax_rate) { create(:tax_rate, company: company, name: 'Sales Tax', rate: 0.08, tax_type: :sales_tax) }

      before do
        product.update!(tax_rate: tax_rate, taxable: true)
        create(:booking_line_item, booking: booking, bookable: product, quantity: 1, price_cents: 10000, days: 1)
      end

      it 'calculates product tax correctly' do
        result = described_class.new(booking).calculate

        expect(result.success?).to be true
        expect(result.total_tax_cents).to eq(800) # 8% of $100
        expect(result.product_taxes[:total_cents]).to eq(800)
      end
    end

    context 'with add_to application method' do
      let(:product) { create(:product, company: company, daily_price_cents: 10000) }
      let(:product_tax) { create(:tax_rate, company: company, name: 'Product Tax', rate: 0.05) }
      let(:customer_tax) { create(:tax_rate, company: company, name: 'Customer Tax', rate: 0.03, application_method: :add_to) }

      before do
        product.update!(tax_rate: product_tax, taxable: true)
        client.update!(tax_rate: customer_tax)
        create(:booking_line_item, booking: booking, bookable: product, quantity: 1, price_cents: 10000, days: 1)
      end

      it 'adds product and customer taxes' do
        result = described_class.new(booking).calculate

        expect(result.success?).to be true
        # Product tax: 5% of $100 = $5
        # Customer tax: 3% of $100 = $3
        # Total: $8
        expect(result.total_tax_cents).to eq(800)
        expect(result.product_taxes[:total_cents]).to eq(500)
        expect(result.customer_tax[:total_cents]).to eq(300)
      end
    end

    context 'with compound application method' do
      let(:product) { create(:product, company: company, daily_price_cents: 10000) }
      let(:product_tax) { create(:tax_rate, company: company, name: 'Product Tax', rate: 0.05) }
      let(:customer_tax) { create(:tax_rate, company: company, name: 'HST', rate: 0.13, application_method: :compound) }

      before do
        product.update!(tax_rate: product_tax, taxable: true)
        client.update!(tax_rate: customer_tax)
        create(:booking_line_item, booking: booking, bookable: product, quantity: 1, price_cents: 10000, days: 1)
      end

      it 'compounds taxes (tax on tax)' do
        result = described_class.new(booking).calculate

        expect(result.success?).to be true
        # Product tax: 5% of $100 = $5
        # Customer tax: 13% of ($100 + $5) = $13.65
        # Total: $13.65
        expect(result.total_tax_cents).to eq(1365)
        expect(result.customer_tax[:base_amount_cents]).to eq(10500) # $100 + $5
      end
    end

    context 'with replace application method' do
      let(:product) { create(:product, company: company, daily_price_cents: 10000) }
      let(:product_tax) { create(:tax_rate, company: company, name: 'Product Tax', rate: 0.05) }
      let(:customer_tax) { create(:tax_rate, company: company, name: 'VAT', rate: 0.20, application_method: :replace) }

      before do
        product.update!(tax_rate: product_tax, taxable: true)
        client.update!(tax_rate: customer_tax)
        create(:booking_line_item, booking: booking, bookable: product, quantity: 1, price_cents: 10000, days: 1)
      end

      it 'replaces product tax with customer tax' do
        result = described_class.new(booking).calculate

        expect(result.success?).to be true
        # Product tax is ignored
        # Customer tax: 20% of $100 = $20
        # Total: $20
        expect(result.total_tax_cents).to eq(2000)
        expect(result.application_method).to eq('replace')
      end
    end

    context 'with multiple line items' do
      let(:product1) { create(:product, company: company, daily_price_cents: 10000) }
      let(:product2) { create(:product, company: company, daily_price_cents: 5000) }
      let(:tax_rate) { create(:tax_rate, company: company, name: 'Sales Tax', rate: 0.08) }

      before do
        product1.update!(tax_rate: tax_rate, taxable: true)
        product2.update!(tax_rate: tax_rate, taxable: true)
        create(:booking_line_item, booking: booking, bookable: product1, quantity: 1, price_cents: 10000, days: 1)
        create(:booking_line_item, booking: booking, bookable: product2, quantity: 2, price_cents: 10000, days: 1)
      end

      it 'calculates tax for all line items' do
        result = described_class.new(booking).calculate

        expect(result.success?).to be true
        # Product1: 8% of $100 = $8
        # Product2: 8% of $100 = $8
        # Total: $16
        expect(result.total_tax_cents).to eq(1600)
        expect(result.product_taxes[:breakdown].length).to eq(2)
      end
    end

    context 'with tax-exempt products' do
      let(:taxable_product) { create(:product, company: company, daily_price_cents: 10000, taxable: true) }
      let(:exempt_product) { create(:product, company: company, daily_price_cents: 5000, taxable: false) }
      let(:tax_rate) { create(:tax_rate, company: company, name: 'Sales Tax', rate: 0.08) }

      before do
        taxable_product.update!(tax_rate: tax_rate)
        create(:booking_line_item, booking: booking, bookable: taxable_product, quantity: 1, price_cents: 10000, days: 1)
        create(:booking_line_item, booking: booking, bookable: exempt_product, quantity: 1, total_price_cents: 5000)
      end

      it 'only taxes taxable products' do
        result = described_class.new(booking).calculate

        expect(result.success?).to be true
        # Only taxable product is taxed: 8% of $100 = $8
        expect(result.total_tax_cents).to eq(800)
        expect(result.product_taxes[:breakdown].length).to eq(1)
      end
    end
  end
end

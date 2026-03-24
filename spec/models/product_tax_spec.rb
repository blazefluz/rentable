require 'rails_helper'

RSpec.describe Product, type: :model do
  let(:company) { create(:company) }
  let(:product) { create(:product, company: company) }

  before do
    ActsAsTenant.current_tenant = company
  end

  describe 'tax associations' do
    it { should belong_to(:tax_rate).optional }
  end

  describe 'tax scopes' do
    let!(:taxable_product) { create(:product, company: company, taxable: true) }
    let!(:exempt_product) { create(:product, company: company, taxable: false) }

    describe '.taxable' do
      it 'returns only taxable products' do
        expect(Product.taxable).to contain_exactly(taxable_product)
      end
    end

    describe '.tax_exempt' do
      it 'returns only tax-exempt products' do
        expect(Product.tax_exempt).to contain_exactly(exempt_product)
      end
    end
  end

  describe '#effective_tax_rate' do
    context 'when product has tax rate assigned' do
      let(:tax_rate) { create(:tax_rate, company: company) }

      before do
        product.update!(tax_rate: tax_rate, taxable: true)
      end

      it 'returns the product tax rate' do
        expect(product.effective_tax_rate).to eq(tax_rate)
      end
    end

    context 'when product has no tax rate but default exists' do
      let(:default_rate) { create(:tax_rate, company: company, is_product_default: true, active: true) }

      before do
        default_rate
        product.update!(tax_rate: nil, taxable: true)
      end

      it 'returns the default product tax rate' do
        expect(product.effective_tax_rate).to eq(default_rate)
      end
    end

    context 'when product is tax exempt' do
      before do
        product.update!(taxable: false)
      end

      it 'returns nil' do
        expect(product.effective_tax_rate).to be_nil
      end
    end
  end

  describe '#calculate_tax' do
    let(:tax_rate) { create(:tax_rate, company: company, rate: 0.08) }

    context 'for taxable product' do
      before do
        product.update!(tax_rate: tax_rate, taxable: true)
      end

      it 'calculates tax correctly' do
        tax = product.calculate_tax(10000, 'USD')
        expect(tax).to eq(800) # 8% of $100
      end
    end

    context 'for tax-exempt product' do
      before do
        product.update!(taxable: false)
      end

      it 'returns zero tax' do
        tax = product.calculate_tax(10000, 'USD')
        expect(tax).to eq(0)
      end
    end
  end

  describe '#mark_tax_exempt!' do
    it 'marks product as tax exempt' do
      product.mark_tax_exempt!(reason: 'Educational material')

      expect(product.taxable).to be false
      expect(product.tax_exempt_reason).to eq('Educational material')
    end
  end

  describe '#mark_taxable!' do
    before do
      product.update!(taxable: false, tax_exempt_reason: 'Some reason')
    end

    it 'marks product as taxable' do
      product.mark_taxable!

      expect(product.taxable).to be true
      expect(product.tax_exempt_reason).to be_nil
    end
  end

  describe '#tax_exempt?' do
    it 'returns true when not taxable' do
      product.update!(taxable: false)
      expect(product.tax_exempt?).to be true
    end

    it 'returns false when taxable' do
      product.update!(taxable: true)
      expect(product.tax_exempt?).to be false
    end
  end
end

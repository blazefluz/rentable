require 'rails_helper'

RSpec.describe Client, type: :model do
  let(:company) { create(:company) }
  let(:client) { create(:client, company: company) }

  before do
    ActsAsTenant.current_tenant = company
  end

  describe 'tax associations' do
    it { should belong_to(:tax_rate).optional }
  end

  describe '#effective_tax_rate' do
    context 'when client has tax rate assigned' do
      let(:tax_rate) { create(:tax_rate, company: company) }

      before do
        client.update!(tax_rate: tax_rate, tax_exempt: false)
      end

      it 'returns the client tax rate' do
        expect(client.effective_tax_rate).to eq(tax_rate)
      end
    end

    context 'when client has no tax rate but default exists' do
      let(:default_rate) { create(:tax_rate, company: company, is_customer_default: true, active: true) }

      before do
        default_rate
        client.update!(tax_rate: nil, tax_exempt: false)
      end

      it 'returns the default customer tax rate' do
        expect(client.effective_tax_rate).to eq(default_rate)
      end
    end

    context 'when client is tax exempt' do
      before do
        client.update!(tax_exempt: true)
      end

      it 'returns nil' do
        expect(client.effective_tax_rate).to be_nil
      end
    end
  end

  describe '#mark_tax_exempt!' do
    it 'marks client as tax exempt' do
      client.mark_tax_exempt!(
        exempt_id: 'EX-12345',
        reason: 'Non-profit organization'
      )

      expect(client.tax_exempt).to be true
      expect(client.tax_exempt_id).to eq('EX-12345')
      expect(client.tax_exempt_reason).to eq('Non-profit organization')
    end
  end

  describe '#remove_tax_exemption!' do
    before do
      client.update!(
        tax_exempt: true,
        tax_exempt_id: 'EX-12345',
        tax_exempt_reason: 'Non-profit'
      )
    end

    it 'removes tax exemption' do
      client.remove_tax_exemption!

      expect(client.tax_exempt).to be false
      expect(client.tax_exempt_id).to be_nil
      expect(client.tax_exempt_reason).to be_nil
    end
  end

  describe '#has_tax_exemption_certificate?' do
    it 'returns true when tax exempt with certificate ID' do
      client.update!(tax_exempt: true, tax_exempt_id: 'EX-12345')
      expect(client.has_tax_exemption_certificate?).to be true
    end

    it 'returns false when tax exempt without certificate ID' do
      client.update!(tax_exempt: true, tax_exempt_id: nil)
      expect(client.has_tax_exemption_certificate?).to be false
    end

    it 'returns false when not tax exempt' do
      client.update!(tax_exempt: false, tax_exempt_id: 'EX-12345')
      expect(client.has_tax_exemption_certificate?).to be false
    end
  end
end

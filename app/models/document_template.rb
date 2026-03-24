class DocumentTemplate < ApplicationRecord
  # Tenant scoping
  default_scope { where(company_id: ActsAsTenant.current_tenant&.id) if ActsAsTenant.current_tenant.present? }

  # Tenant association
  belongs_to :company

  # Enums
  enum :template_type, {
    invoice: 0,
    quote: 1,
    contract: 2,
    packing_list: 3,
    delivery_note: 4,
    receipt: 5
  }, prefix: true

  # Validations
  validates :template_type, presence: true, uniqueness: { scope: :company_id, message: 'Only one template per document type allowed per company' }
  validates :name, presence: true
  validates :content, presence: true

  # Scopes
  scope :active, -> { where(active: true, deleted: false) }
  scope :by_type, ->(type) { where(template_type: type) }

  # Class methods
  def self.find_for_type(template_type)
    active.by_type(template_type).first
  end

  def self.initialize_for_company(company)
    template_types.keys.map do |template_type|
      find_or_initialize_by(company: company, template_type: template_type) do |template|
        template.name = default_name_for(template_type)
        template.description = default_description_for(template_type)
        template.content = default_content_for(template_type)
        template.custom_css = default_css
        template.variables = default_variables_for(template_type)
        template.active = true
      end.tap(&:save!)
    end
  end

  def self.default_name_for(template_type)
    "#{template_type.to_s.titleize} Template"
  end

  def self.default_description_for(template_type)
    "Standard #{template_type.to_s.humanize.downcase} template"
  end

  def self.default_content_for(template_type)
    case template_type.to_sym
    when :invoice then default_invoice_content
    when :quote then default_quote_content
    when :contract then default_contract_content
    when :packing_list then default_packing_list_content
    when :delivery_note then default_delivery_note_content
    when :receipt then default_receipt_content
    else ''
    end
  end

  def self.default_css
    <<~CSS
      /* Document Styles */
      body {
        font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;
        line-height: 1.6;
        color: #333;
        max-width: 800px;
        margin: 0 auto;
        padding: 20px;
      }

      /* Company Header */
      .company-header {
        text-align: center;
        margin-bottom: 30px;
        padding-bottom: 20px;
        border-bottom: 2px solid #e5e7eb;
      }

      .company-logo {
        max-width: 200px;
        height: auto;
        margin-bottom: 15px;
      }

      .company-header h1 {
        margin: 10px 0;
        font-size: 24px;
        color: #111;
      }

      .company-header p {
        margin: 5px 0;
        font-size: 14px;
        color: #666;
      }

      /* Document Title */
      h2 {
        text-align: center;
        font-size: 28px;
        margin: 30px 0 20px;
        color: #111;
        text-transform: uppercase;
        letter-spacing: 1px;
      }

      h3 {
        font-size: 16px;
        margin: 20px 0 10px;
        color: #111;
        border-bottom: 1px solid #e5e7eb;
        padding-bottom: 5px;
      }

      h4 {
        font-size: 14px;
        margin: 15px 0 8px;
        color: #374151;
      }

      /* Metadata Sections */
      .invoice-header, .quote-header, .contract-header,
      .packing-list-header, .delivery-note-header, .receipt-header {
        background-color: #f9fafb;
        padding: 15px;
        margin-bottom: 20px;
        border-radius: 6px;
      }

      .invoice-meta, .quote-meta, .contract-meta,
      .packing-list-meta, .delivery-note-meta, .receipt-meta {
        display: grid;
        grid-template-columns: repeat(2, 1fr);
        gap: 8px;
      }

      /* Customer Details */
      .customer-details {
        display: grid;
        grid-template-columns: repeat(2, 1fr);
        gap: 20px;
        margin-bottom: 20px;
      }

      .bill-to, .ship-to, .prepared-for, .deliver-to {
        background-color: #f9fafb;
        padding: 15px;
        border-radius: 6px;
      }

      /* Tables */
      table {
        width: 100%;
        border-collapse: collapse;
        margin: 15px 0;
      }

      table thead {
        background-color: #f3f4f6;
      }

      table th {
        text-align: left;
        padding: 12px;
        font-weight: 600;
        font-size: 14px;
        color: #111;
        border-bottom: 2px solid #e5e7eb;
      }

      table td {
        padding: 10px 12px;
        border-bottom: 1px solid #e5e7eb;
        font-size: 14px;
      }

      table tr:last-child td {
        border-bottom: none;
      }

      /* Totals */
      .invoice-totals, .quote-totals, .receipt-breakdown, .payment-application {
        margin: 30px 0;
        border-top: 2px solid #e5e7eb;
        padding-top: 15px;
      }

      .invoice-totals table, .quote-totals table,
      .receipt-breakdown table, .payment-application table {
        max-width: 400px;
        margin-left: auto;
      }

      .total-row, .balance-row, .payment-row {
        font-weight: bold;
        font-size: 16px;
        background-color: #f9fafb;
      }

      .total-row td, .balance-row td, .payment-row td {
        padding: 15px 12px;
        border-top: 2px solid #111;
        border-bottom: 2px solid #111;
      }

      /* Rental Period */
      .rental-period {
        background-color: #eff6ff;
        padding: 15px;
        margin: 20px 0;
        border-radius: 6px;
        border-left: 4px solid #3b82f6;
      }

      /* Payment Info Box */
      .payment-info-box {
        background-color: #f0fdf4;
        padding: 20px;
        margin: 20px 0;
        border-radius: 6px;
        border-left: 4px solid #22c55e;
        text-align: center;
      }

      .amount-paid {
        font-size: 24px;
        color: #16a34a;
        margin: 10px 0;
      }

      /* Notes and Terms */
      .invoice-notes, .quote-notes, .contract-notes,
      .packing-list-notes, .delivery-notes, .receipt-notes {
        background-color: #fffbeb;
        padding: 15px;
        margin: 20px 0;
        border-radius: 6px;
        border-left: 4px solid #f59e0b;
      }

      .invoice-terms, .quote-terms, .contract-terms {
        margin: 20px 0;
        font-size: 14px;
        color: #4b5563;
      }

      /* Special Sections */
      .special-handling, .high-value-items, .issues {
        background-color: #fef2f2;
        padding: 15px;
        margin: 15px 0;
        border-radius: 6px;
        border-left: 4px solid #ef4444;
      }

      .insurance-note {
        color: #dc2626;
        font-weight: 600;
      }

      /* Checklists */
      .verification-checklist, .setup-checklist {
        margin: 15px 0;
        padding-left: 0;
        list-style: none;
      }

      .verification-checklist p, .setup-checklist p {
        padding: 8px 0;
        margin: 0;
      }

      /* Signatures */
      .signature-block {
        margin: 30px 0;
        padding: 20px;
        border: 1px solid #e5e7eb;
        border-radius: 6px;
        background-color: #fafafa;
      }

      .signature-line {
        margin: 20px 0;
        padding-top: 40px;
        border-top: 2px solid #111;
      }

      /* Footer */
      .invoice-footer, .quote-footer, .contract-footer,
      .packing-list-disclaimer, .delivery-note-footer, .receipt-footer {
        margin-top: 40px;
        padding-top: 20px;
        border-top: 2px solid #e5e7eb;
        text-align: center;
        font-size: 13px;
        color: #6b7280;
      }

      .thank-you {
        font-size: 16px;
        color: #111;
        margin: 15px 0;
      }

      .legal, .confidential, .authenticity {
        font-size: 11px;
        color: #9ca3af;
        font-style: italic;
        margin-top: 10px;
      }

      /* Confirmation Box */
      .confirmation-box {
        background-color: #f0fdf4;
        padding: 15px;
        margin: 20px 0;
        border-radius: 6px;
        border: 1px solid #22c55e;
        text-align: center;
        color: #16a34a;
      }

      /* Utilities */
      hr {
        border: none;
        border-top: 1px solid #e5e7eb;
        margin: 20px 0;
      }

      strong {
        font-weight: 600;
        color: #111;
      }

      /* Print Styles */
      @media print {
        body {
          padding: 0;
          font-size: 12px;
        }

        .company-logo {
          max-width: 150px;
        }

        h2 {
          font-size: 22px;
        }

        .signature-line {
          padding-top: 60px;
        }
      }
    CSS
  end

  def self.default_variables_for(template_type)
    base_variables = {
      company_logo: 'Company logo URL',
      company_name: 'Company name',
      company_address: 'Company address',
      company_email: 'Company email',
      company_phone: 'Company phone number',
      company_website: 'Company website',
      company_tax_id: 'Company tax ID',
      customer_name: 'Customer name',
      customer_company: 'Customer company name',
      customer_address: 'Customer address',
      customer_email: 'Customer email',
      customer_phone: 'Customer phone',
      customer_tax_id: 'Customer tax ID',
      booking_reference: 'Booking reference number',
      rental_start_date: 'Rental start date',
      rental_end_date: 'Rental end date',
      rental_duration: 'Rental duration',
      line_items_table: 'Table of line items',
      subtotal: 'Subtotal amount',
      tax: 'Tax amount',
      tax_rate: 'Tax rate percentage',
      total: 'Total amount',
      notes: 'Additional notes'
    }

    case template_type.to_sym
    when :invoice
      base_variables.merge(
        invoice_number: 'Invoice number',
        invoice_date: 'Invoice date',
        due_date: 'Payment due date',
        po_number: 'Purchase order number',
        sales_rep: 'Sales representative',
        shipping_address: 'Shipping address',
        discount: 'Discount amount',
        discount_code: 'Discount code',
        delivery_fee: 'Delivery fee',
        setup_fee: 'Setup fee',
        security_deposit: 'Security deposit',
        paid: 'Amount paid',
        balance: 'Balance due',
        payment_history: 'Payment history table',
        payment_terms: 'Payment terms text',
        payment_days: 'Number of days until payment due',
        late_fee_policy: 'Late fee policy',
        payment_instructions: 'Payment instructions',
        bank_details: 'Bank transfer details',
        payment_url: 'Online payment URL',
        company_slogan: 'Company slogan',
        legal_disclaimer: 'Legal disclaimer'
      )
    when :quote
      base_variables.merge(
        quote_number: 'Quote number',
        quote_date: 'Quote date',
        valid_until: 'Quote valid until date',
        project_name: 'Project name',
        event_location: 'Event location',
        event_type: 'Event type',
        expected_attendance: 'Expected attendance',
        discount: 'Discount amount',
        discount_code: 'Discount code',
        delivery_fee: 'Delivery fee',
        setup_fee: 'Setup fee',
        labor_fee: 'Labor fee',
        deposit_required: 'Deposit amount required',
        special_conditions: 'Special conditions',
        availability_note: 'Availability note',
        package_options: 'Package options',
        optional_addons: 'Optional add-ons',
        payment_schedule: 'Payment schedule',
        accepted_payment_methods: 'Accepted payment methods',
        cancellation_policy: 'Cancellation policy',
        accept_url: 'Quote acceptance URL',
        contact_person: 'Contact person',
        contact_email: 'Contact email',
        contact_phone: 'Contact phone'
      )
    when :contract
      base_variables.merge(
        contract_number: 'Contract number',
        contract_date: 'Contract date',
        contract_title: 'Contract title',
        effective_date: 'Effective date',
        expiration_date: 'Expiration date',
        contract_version: 'Contract version',
        company_registration_number: 'Company registration number',
        authorized_signatory: 'Authorized signatory name',
        signatory_title: 'Signatory title',
        customer_signatory: 'Customer signatory name',
        customer_title: 'Customer title',
        delivery_date: 'Delivery date',
        pickup_date: 'Pickup date',
        delivery_address: 'Delivery address',
        event_type: 'Event type',
        delivery_fee: 'Delivery fee',
        security_deposit: 'Security deposit',
        deposit_amount: 'Deposit amount',
        balance_amount: 'Balance amount',
        balance_due_date: 'Balance due date',
        custom_terms: 'Custom terms and conditions',
        extension_policy: 'Extension policy',
        delivery_terms: 'Delivery terms',
        damage_policy: 'Damage policy',
        late_fee_rate: 'Late fee rate',
        late_fee_period: 'Late fee period',
        insurance_requirements: 'Insurance requirements',
        governing_jurisdiction: 'Governing jurisdiction',
        special_conditions: 'Special conditions',
        company_signature: 'Company signature',
        customer_signature: 'Customer signature',
        signature_date: 'Signature date',
        customer_signature_date: 'Customer signature date'
      )
    when :packing_list
      base_variables.merge(
        packing_list_number: 'Packing list number',
        issue_date: 'Issue date',
        invoice_number: 'Related invoice number',
        contract_number: 'Related contract number',
        order_number: 'Order number',
        delivery_contact: 'Delivery contact person',
        delivery_date: 'Scheduled delivery date',
        delivery_time_window: 'Delivery time window',
        pickup_date: 'Scheduled pickup date',
        special_delivery_instructions: 'Special delivery instructions',
        event_name: 'Event name',
        total_items: 'Total items count',
        total_packages: 'Total packages count',
        total_weight: 'Total weight',
        total_volume: 'Total volume',
        fragile_items: 'Fragile items list',
        high_value_items: 'High value items',
        assembly_required: 'Assembly notes',
        accessories: 'Accessories list',
        condition_checklist: 'Condition checklist table',
        custom_checklist: 'Custom checklist items',
        packed_by: 'Packed by name',
        packed_signature: 'Packed by signature',
        packed_date: 'Packed date',
        verified_by: 'Verified by name',
        verified_signature: 'Verified by signature',
        verified_date: 'Verified date',
        quality_check_by: 'Quality check by name',
        quality_check_signature: 'Quality check signature',
        quality_check_date: 'Quality check date',
        shipping_method: 'Shipping method',
        tracking_number: 'Tracking number',
        carrier: 'Carrier name',
        number_of_packages: 'Number of packages',
        warehouse_location: 'Warehouse location',
        bay_number: 'Bay/aisle number',
        return_instructions: 'Return instructions'
      )
    when :delivery_note
      base_variables.merge(
        delivery_note_number: 'Delivery note number',
        issue_date: 'Issue date',
        delivery_date: 'Delivery date',
        invoice_number: 'Related invoice number',
        contract_number: 'Related contract number',
        packing_list_number: 'Related packing list number',
        delivery_contact_name: 'Delivery contact name',
        delivery_contact_phone: 'Delivery contact phone',
        delivery_contact_email: 'Delivery contact email',
        access_instructions: 'Access instructions',
        gate_code: 'Gate/access code',
        delivery_time_window: 'Delivery time window',
        actual_delivery_time: 'Actual delivery time',
        estimated_duration: 'Estimated setup duration',
        pickup_date: 'Scheduled pickup date',
        event_name: 'Event name',
        total_items: 'Total items delivered',
        total_packages: 'Total packages',
        condition_table: 'Equipment condition table',
        setup_required: 'Setup required flag',
        custom_setup_steps: 'Custom setup steps',
        setup_notes: 'Setup notes',
        missing_items: 'Missing items',
        damaged_items: 'Damaged items',
        special_instructions: 'Special instructions',
        safety_warnings: 'Safety warnings',
        operating_instructions: 'Operating instructions',
        delivered_by: 'Delivered by name',
        driver_phone: 'Driver phone',
        vehicle_info: 'Vehicle information',
        assistant_name: 'Assistant name',
        technician_name: 'Technician name',
        received_by: 'Received by name',
        received_by_title: 'Received by title',
        customer_signature: 'Customer signature',
        driver_signature: 'Driver signature',
        signature_date: 'Signature date',
        signature_time: 'Signature time',
        delivery_completion_date: 'Delivery completion date',
        delivery_completion_time: 'Delivery completion time',
        delivery_photos: 'Delivery photos',
        pickup_instructions: 'Pickup instructions',
        emergency_contact: 'Emergency contact'
      )
    when :receipt
      base_variables.merge(
        receipt_number: 'Receipt number',
        issue_date: 'Receipt issue date',
        payment_date: 'Payment date',
        payment_time: 'Payment time',
        transaction_id: 'Transaction ID',
        invoice_number: 'Related invoice number',
        amount: 'Payment amount',
        payment_method: 'Payment method',
        payment_reference: 'Payment reference',
        check_number: 'Check number',
        card_last_four: 'Card last 4 digits',
        authorization_code: 'Authorization code',
        event_name: 'Event name',
        discount: 'Discount amount',
        delivery_fee: 'Delivery fee',
        total_due: 'Total due',
        previous_payments: 'Previous payments',
        total_paid: 'Total paid',
        balance: 'Balance remaining',
        payment_allocation: 'Payment allocation details',
        payment_history: 'Payment history table',
        line_items: 'Line items table',
        next_payment_due: 'Next payment due flag',
        next_payment_amount: 'Next payment amount',
        next_payment_date: 'Next payment date',
        payment_schedule: 'Payment schedule',
        refund_policy: 'Refund policy',
        tax_breakdown: 'Tax breakdown',
        special_instructions: 'Special instructions',
        processed_by: 'Processed by name',
        processed_location: 'Processing location',
        accounts_receivable_contact: 'AR contact',
        business_hours: 'Business hours',
        tax_deductible: 'Tax deductible flag',
        company_slogan: 'Company slogan',
        legal_disclaimer: 'Legal disclaimer',
        payment_confirmation: 'Payment confirmation flag',
        digital_signature: 'Digital signature',
        verification_code: 'Verification code',
        receipt_url: 'Receipt online URL'
      )
    else
      base_variables
    end
  end

  def self.create_default_templates(company)
    templates = []

    # Invoice template
    templates << create!(
      company: company,
      template_type: :invoice,
      name: 'Invoice Template',
      description: 'Standard invoice template',
      content: default_invoice_content,
      active: true
    )

    # Quote template
    templates << create!(
      company: company,
      template_type: :quote,
      name: 'Quote Template',
      description: 'Standard quote template',
      content: default_quote_content,
      active: true
    )

    # Contract template
    templates << create!(
      company: company,
      template_type: :contract,
      name: 'Contract Template',
      description: 'Standard contract template',
      content: default_contract_content,
      active: true
    )

    # Packing list template
    templates << create!(
      company: company,
      template_type: :packing_list,
      name: 'Packing List Template',
      description: 'Standard packing list template',
      content: default_packing_list_content,
      active: true
    )

    # Delivery note template
    templates << create!(
      company: company,
      template_type: :delivery_note,
      name: 'Delivery Note Template',
      description: 'Standard delivery note template',
      content: default_delivery_note_content,
      active: true
    )

    # Receipt template
    templates << create!(
      company: company,
      template_type: :receipt,
      name: 'Receipt Template',
      description: 'Standard receipt template',
      content: default_receipt_content,
      active: true
    )

    templates
  end

  # Instance methods
  def render_content(variables = {})
    result = content.dup

    # Substitute variables in format {{variable_name}}
    variables.each do |key, value|
      result.gsub!("{{#{key}}}", value.to_s)
    end

    # Handle default variables
    default_variables.each do |key, value|
      result.gsub!("{{#{key}}}", value.to_s) unless variables.key?(key)
    end

    result
  end

  def default_variables
    variables || {}
  end

  def soft_delete!
    update!(deleted: true, active: false)
  end

  private

  def self.default_invoice_content
    <<~HTML
      <div class="invoice">
        <!-- Company Header -->
        <div class="company-header">
          {{#if company_logo}}
          <img src="{{company_logo}}" alt="{{company_name}}" class="company-logo" />
          {{/if}}
          <h1>{{company_name}}</h1>
          <p>{{company_address}}</p>
          <p>{{company_email}} | {{company_phone}}</p>
          {{#if company_website}}
          <p>{{company_website}}</p>
          {{/if}}
          {{#if company_tax_id}}
          <p>Tax ID: {{company_tax_id}}</p>
          {{/if}}
        </div>

        <hr />

        <!-- Document Title & Metadata -->
        <h2>INVOICE</h2>
        <div class="invoice-header">
          <div class="invoice-meta">
            <p><strong>Invoice #:</strong> {{invoice_number}}</p>
            <p><strong>Invoice Date:</strong> {{invoice_date}}</p>
            <p><strong>Due Date:</strong> {{due_date}}</p>
            {{#if booking_reference}}
            <p><strong>Booking #:</strong> {{booking_reference}}</p>
            {{/if}}
            {{#if po_number}}
            <p><strong>PO #:</strong> {{po_number}}</p>
            {{/if}}
            {{#if sales_rep}}
            <p><strong>Sales Rep:</strong> {{sales_rep}}</p>
            {{/if}}
          </div>
        </div>

        <!-- Customer Details -->
        <div class="customer-details">
          <div class="bill-to">
            <h3>Bill To:</h3>
            <p><strong>{{customer_name}}</strong></p>
            {{#if customer_company}}
            <p>{{customer_company}}</p>
            {{/if}}
            {{#if customer_tax_id}}
            <p>Tax ID: {{customer_tax_id}}</p>
            {{/if}}
            <p>{{customer_address}}</p>
            <p>{{customer_email}}</p>
            <p>{{customer_phone}}</p>
          </div>
          {{#if shipping_address}}
          <div class="ship-to">
            <h3>Ship To:</h3>
            <p>{{shipping_address}}</p>
          </div>
          {{/if}}
        </div>

        <!-- Rental Period -->
        {{#if rental_start_date}}
        <div class="rental-period">
          <h3>Rental Period</h3>
          <p><strong>Start:</strong> {{rental_start_date}}</p>
          <p><strong>End:</strong> {{rental_end_date}}</p>
          <p><strong>Duration:</strong> {{rental_duration}}</p>
        </div>
        {{/if}}

        <!-- Line Items -->
        <div class="invoice-items">
          <h3>Items & Services</h3>
          {{line_items_table}}
        </div>

        <!-- Totals -->
        <div class="invoice-totals">
          <table>
            <tr>
              <td>Subtotal:</td>
              <td>{{subtotal}}</td>
            </tr>
            {{#if discount}}
            <tr>
              <td>Discount {{#if discount_code}}({{discount_code}}){{/if}}:</td>
              <td>-{{discount}}</td>
            </tr>
            {{/if}}
            {{#if delivery_fee}}
            <tr>
              <td>Delivery Fee:</td>
              <td>{{delivery_fee}}</td>
            </tr>
            {{/if}}
            {{#if setup_fee}}
            <tr>
              <td>Setup Fee:</td>
              <td>{{setup_fee}}</td>
            </tr>
            {{/if}}
            <tr>
              <td>Tax {{#if tax_rate}}({{tax_rate}}%){{/if}}:</td>
              <td>{{tax}}</td>
            </tr>
            {{#if security_deposit}}
            <tr>
              <td>Security Deposit:</td>
              <td>{{security_deposit}}</td>
            </tr>
            {{/if}}
            <tr class="total-row">
              <td><strong>Total:</strong></td>
              <td><strong>{{total}}</strong></td>
            </tr>
            {{#if paid}}
            <tr>
              <td>Amount Paid:</td>
              <td>{{paid}}</td>
            </tr>
            {{/if}}
            <tr class="balance-row">
              <td><strong>Balance Due:</strong></td>
              <td><strong>{{balance}}</strong></td>
            </tr>
          </table>
        </div>

        <!-- Payment History -->
        {{#if payment_history}}
        <div class="payment-history">
          <h3>Payment History</h3>
          {{payment_history}}
        </div>
        {{/if}}

        <!-- Notes -->
        {{#if notes}}
        <div class="invoice-notes">
          <h3>Notes</h3>
          <p>{{notes}}</p>
        </div>
        {{/if}}

        <!-- Terms & Conditions -->
        <div class="invoice-terms">
          <h3>Payment Terms</h3>
          {{#if payment_terms}}
          <p>{{payment_terms}}</p>
          {{else}}
          <p>Payment due within {{payment_days}} days of invoice date.</p>
          {{/if}}
          {{#if late_fee_policy}}
          <p><strong>Late Fee:</strong> {{late_fee_policy}}</p>
          {{/if}}
        </div>

        <!-- Payment Instructions -->
        <div class="payment-instructions">
          <h3>Payment Methods</h3>
          {{#if payment_instructions}}
          <p>{{payment_instructions}}</p>
          {{/if}}
          {{#if bank_details}}
          <div class="bank-details">
            <p><strong>Bank Transfer Details:</strong></p>
            <p>{{bank_details}}</p>
          </div>
          {{/if}}
          {{#if payment_url}}
          <p><strong>Pay Online:</strong> {{payment_url}}</p>
          {{/if}}
        </div>

        <!-- Footer -->
        <div class="invoice-footer">
          <p><strong>Thank you for your business!</strong></p>
          {{#if company_slogan}}
          <p><em>{{company_slogan}}</em></p>
          {{/if}}
          <p class="legal">{{legal_disclaimer}}</p>
        </div>
      </div>
    HTML
  end

  def self.default_quote_content
    <<~HTML
      <div class="quote">
        <!-- Company Header -->
        <div class="company-header">
          {{#if company_logo}}
          <img src="{{company_logo}}" alt="{{company_name}}" class="company-logo" />
          {{/if}}
          <h1>{{company_name}}</h1>
          <p>{{company_address}}</p>
          <p>{{company_email}} | {{company_phone}}</p>
          {{#if company_website}}
          <p>{{company_website}}</p>
          {{/if}}
          {{#if company_tax_id}}
          <p>Tax ID: {{company_tax_id}}</p>
          {{/if}}
        </div>

        <hr />

        <!-- Document Title & Metadata -->
        <h2>QUOTATION</h2>
        <div class="quote-header">
          <div class="quote-meta">
            <p><strong>Quote #:</strong> {{quote_number}}</p>
            <p><strong>Date:</strong> {{quote_date}}</p>
            <p><strong>Valid Until:</strong> {{valid_until}}</p>
            {{#if booking_reference}}
            <p><strong>Booking #:</strong> {{booking_reference}}</p>
            {{/if}}
            {{#if project_name}}
            <p><strong>Project:</strong> {{project_name}}</p>
            {{/if}}
            {{#if sales_rep}}
            <p><strong>Sales Rep:</strong> {{sales_rep}}</p>
            {{/if}}
          </div>
        </div>

        <!-- Customer Details -->
        <div class="customer-details">
          <div class="prepared-for">
            <h3>Prepared For:</h3>
            <p><strong>{{customer_name}}</strong></p>
            {{#if customer_company}}
            <p>{{customer_company}}</p>
            {{/if}}
            {{#if customer_title}}
            <p>{{customer_title}}</p>
            {{/if}}
            {{#if customer_tax_id}}
            <p>Tax ID: {{customer_tax_id}}</p>
            {{/if}}
            <p>{{customer_address}}</p>
            <p>{{customer_email}}</p>
            <p>{{customer_phone}}</p>
          </div>
          {{#if event_location}}
          <div class="event-location">
            <h3>Event Location:</h3>
            <p>{{event_location}}</p>
          </div>
          {{/if}}
        </div>

        <!-- Rental Period -->
        {{#if rental_start_date}}
        <div class="rental-period">
          <h3>Proposed Rental Period</h3>
          <p><strong>Start:</strong> {{rental_start_date}}</p>
          <p><strong>End:</strong> {{rental_end_date}}</p>
          <p><strong>Duration:</strong> {{rental_duration}}</p>
          {{#if event_type}}
          <p><strong>Event Type:</strong> {{event_type}}</p>
          {{/if}}
          {{#if expected_attendance}}
          <p><strong>Expected Attendance:</strong> {{expected_attendance}}</p>
          {{/if}}
        </div>
        {{/if}}

        <!-- Line Items -->
        <div class="quote-items">
          <h3>Proposed Rental Items & Services</h3>
          {{line_items_table}}
        </div>

        <!-- Pricing Summary -->
        <div class="quote-totals">
          <table>
            <tr>
              <td>Subtotal:</td>
              <td>{{subtotal}}</td>
            </tr>
            {{#if discount}}
            <tr>
              <td>Discount {{#if discount_code}}({{discount_code}}){{/if}}:</td>
              <td>-{{discount}}</td>
            </tr>
            {{/if}}
            {{#if delivery_fee}}
            <tr>
              <td>Delivery & Setup Fee:</td>
              <td>{{delivery_fee}}</td>
            </tr>
            {{/if}}
            {{#if setup_fee}}
            <tr>
              <td>Installation Fee:</td>
              <td>{{setup_fee}}</td>
            </tr>
            {{/if}}
            {{#if labor_fee}}
            <tr>
              <td>Labor Fee:</td>
              <td>{{labor_fee}}</td>
            </tr>
            {{/if}}
            <tr>
              <td>Tax {{#if tax_rate}}({{tax_rate}}%){{/if}}:</td>
              <td>{{tax}}</td>
            </tr>
            {{#if security_deposit}}
            <tr>
              <td>Security Deposit (Refundable):</td>
              <td>{{security_deposit}}</td>
            </tr>
            {{/if}}
            <tr class="total-row">
              <td><strong>Total Investment:</strong></td>
              <td><strong>{{total}}</strong></td>
            </tr>
            {{#if deposit_required}}
            <tr class="deposit-row">
              <td><strong>Deposit Required to Book:</strong></td>
              <td><strong>{{deposit_required}}</strong></td>
            </tr>
            {{/if}}
          </table>
        </div>

        <!-- Quote Validity & Acceptance -->
        <div class="quote-validity">
          <h3>Quote Validity</h3>
          <p>This quote is valid until <strong>{{valid_until}}</strong>. After this date, pricing and availability may change.</p>
          {{#if special_conditions}}
          <p><strong>Special Conditions:</strong> {{special_conditions}}</p>
          {{/if}}
          {{#if availability_note}}
          <p><strong>Availability:</strong> {{availability_note}}</p>
          {{/if}}
        </div>

        <!-- Package Options -->
        {{#if package_options}}
        <div class="package-options">
          <h3>Available Packages</h3>
          {{package_options}}
        </div>
        {{/if}}

        <!-- Optional Add-ons -->
        {{#if optional_addons}}
        <div class="optional-addons">
          <h3>Optional Add-ons</h3>
          {{optional_addons}}
        </div>
        {{/if}}

        <!-- Payment Terms -->
        <div class="payment-terms">
          <h3>Payment Terms</h3>
          {{#if payment_schedule}}
          <p>{{payment_schedule}}</p>
          {{else}}
          <p>{{deposit_percentage}}% deposit required to secure booking. Balance due {{balance_due_timing}}.</p>
          {{/if}}
          {{#if accepted_payment_methods}}
          <p><strong>Accepted Payment Methods:</strong> {{accepted_payment_methods}}</p>
          {{/if}}
        </div>

        <!-- Terms & Conditions -->
        <div class="quote-terms">
          <h3>Terms & Conditions</h3>
          {{#if terms}}
          {{terms}}
          {{else}}
          <ul>
            <li>All rentals are subject to availability at time of booking</li>
            <li>Equipment must be returned in the same condition as received</li>
            <li>Client is responsible for any loss or damage during rental period</li>
            <li>Cancellation policy applies as per rental agreement</li>
            <li>Delivery times are estimates and subject to change</li>
          </ul>
          {{/if}}
          {{#if cancellation_policy}}
          <p><strong>Cancellation Policy:</strong> {{cancellation_policy}}</p>
          {{/if}}
        </div>

        <!-- Next Steps -->
        <div class="next-steps">
          <h3>Ready to Proceed?</h3>
          <p>To accept this quote and proceed with your booking:</p>
          <ol>
            <li>Review the items, dates, and pricing above</li>
            <li>Contact us with any questions or modifications</li>
            <li>Pay the required deposit to secure your rental</li>
            <li>Receive your booking confirmation</li>
          </ol>
          {{#if accept_url}}
          <p><strong>Accept Quote Online:</strong> {{accept_url}}</p>
          {{/if}}
          {{#if contact_person}}
          <p><strong>Questions? Contact:</strong> {{contact_person}} at {{contact_email}} or {{contact_phone}}</p>
          {{/if}}
        </div>

        <!-- Notes -->
        {{#if notes}}
        <div class="quote-notes">
          <h3>Additional Notes</h3>
          <p>{{notes}}</p>
        </div>
        {{/if}}

        <!-- Footer -->
        <div class="quote-footer">
          <p><strong>We look forward to serving you!</strong></p>
          {{#if company_slogan}}
          <p><em>{{company_slogan}}</em></p>
          {{/if}}
          <p class="legal">{{legal_disclaimer}}</p>
        </div>
      </div>
    HTML
  end

  def self.default_contract_content
    <<~HTML
      <div class="contract">
        <!-- Company Header -->
        <div class="company-header">
          {{#if company_logo}}
          <img src="{{company_logo}}" alt="{{company_name}}" class="company-logo" />
          {{/if}}
          <h1>{{company_name}}</h1>
          <p>{{company_address}}</p>
          <p>{{company_email}} | {{company_phone}}</p>
          {{#if company_website}}
          <p>{{company_website}}</p>
          {{/if}}
          {{#if company_tax_id}}
          <p>Tax ID: {{company_tax_id}}</p>
          {{/if}}
          {{#if company_registration_number}}
          <p>Registration #: {{company_registration_number}}</p>
          {{/if}}
        </div>

        <hr />

        <!-- Document Title & Metadata -->
        <h2>{{contract_title}}</h2>
        <div class="contract-header">
          <div class="contract-meta">
            <p><strong>Contract #:</strong> {{contract_number}}</p>
            <p><strong>Contract Date:</strong> {{contract_date}}</p>
            <p><strong>Effective Date:</strong> {{effective_date}}</p>
            {{#if expiration_date}}
            <p><strong>Expiration Date:</strong> {{expiration_date}}</p>
            {{/if}}
            {{#if booking_reference}}
            <p><strong>Booking #:</strong> {{booking_reference}}</p>
            {{/if}}
            {{#if contract_version}}
            <p><strong>Version:</strong> {{contract_version}}</p>
            {{/if}}
          </div>
        </div>

        <!-- Contract Parties -->
        <div class="contract-parties">
          <h3>This Agreement is between:</h3>

          <div class="party-provider">
            <h4>Provider ("Company"):</h4>
            <p><strong>{{company_name}}</strong></p>
            <p>{{company_address}}</p>
            {{#if company_registration_number}}
            <p>Registration Number: {{company_registration_number}}</p>
            {{/if}}
            {{#if company_tax_id}}
            <p>Tax ID: {{company_tax_id}}</p>
            {{/if}}
            <p>Email: {{company_email}}</p>
            <p>Phone: {{company_phone}}</p>
            {{#if authorized_signatory}}
            <p>Authorized Representative: {{authorized_signatory}}</p>
            {{/if}}
          </div>

          <div class="party-customer">
            <h4>Customer ("Client"):</h4>
            <p><strong>{{customer_name}}</strong></p>
            {{#if customer_company}}
            <p>{{customer_company}}</p>
            {{/if}}
            <p>{{customer_address}}</p>
            {{#if customer_tax_id}}
            <p>Tax ID: {{customer_tax_id}}</p>
            {{/if}}
            <p>Email: {{customer_email}}</p>
            <p>Phone: {{customer_phone}}</p>
            {{#if customer_signatory}}
            <p>Authorized Representative: {{customer_signatory}}</p>
            {{/if}}
          </div>
        </div>

        <!-- Rental Details -->
        <div class="rental-details">
          <h3>Rental Details</h3>
          <p><strong>Rental Period:</strong> {{rental_start_date}} to {{rental_end_date}}</p>
          <p><strong>Duration:</strong> {{rental_duration}}</p>
          {{#if delivery_date}}
          <p><strong>Delivery Date:</strong> {{delivery_date}}</p>
          {{/if}}
          {{#if pickup_date}}
          <p><strong>Pickup Date:</strong> {{pickup_date}}</p>
          {{/if}}
          {{#if delivery_address}}
          <p><strong>Delivery Location:</strong> {{delivery_address}}</p>
          {{/if}}
          {{#if event_type}}
          <p><strong>Event Type:</strong> {{event_type}}</p>
          {{/if}}
        </div>

        <!-- Equipment/Items -->
        <div class="contract-items">
          <h3>Equipment & Services</h3>
          {{line_items_table}}
        </div>

        <!-- Financial Terms -->
        <div class="financial-terms">
          <h3>Financial Terms</h3>
          <table>
            <tr>
              <td>Rental Fee:</td>
              <td>{{subtotal}}</td>
            </tr>
            {{#if delivery_fee}}
            <tr>
              <td>Delivery & Setup Fee:</td>
              <td>{{delivery_fee}}</td>
            </tr>
            {{/if}}
            {{#if tax}}
            <tr>
              <td>Tax:</td>
              <td>{{tax}}</td>
            </tr>
            {{/if}}
            <tr class="total-row">
              <td><strong>Total Contract Value:</strong></td>
              <td><strong>{{total}}</strong></td>
            </tr>
            {{#if security_deposit}}
            <tr>
              <td>Security Deposit (Refundable):</td>
              <td>{{security_deposit}}</td>
            </tr>
            {{/if}}
          </table>

          <h4>Payment Schedule:</h4>
          {{#if payment_schedule}}
          {{payment_schedule}}
          {{else}}
          <ul>
            <li>Deposit: {{deposit_amount}} due upon signing</li>
            <li>Balance: {{balance_amount}} due {{balance_due_date}}</li>
          </ul>
          {{/if}}
        </div>

        <!-- Terms & Conditions -->
        <div class="contract-terms">
          <h3>Terms & Conditions</h3>

          {{#if custom_terms}}
          {{custom_terms}}
          {{else}}

          <h4>1. Scope of Agreement</h4>
          <p>The Company agrees to rent the equipment listed above to the Client for the specified rental period. This agreement is subject to all terms and conditions stated herein.</p>

          <h4>2. Rental Period & Extensions</h4>
          <p>The rental period begins on {{rental_start_date}} and ends on {{rental_end_date}}. Any extension requires written authorization from the Company and may be subject to additional fees.</p>
          {{#if extension_policy}}
          <p>Extension Policy: {{extension_policy}}</p>
          {{/if}}

          <h4>3. Delivery & Pickup</h4>
          <p>The Company will deliver equipment to the specified location. The Client must ensure someone is available to receive the equipment. The Client is responsible for the equipment from delivery until pickup.</p>
          {{#if delivery_terms}}
          <p>{{delivery_terms}}</p>
          {{/if}}

          <h4>4. Use of Equipment</h4>
          <p>The Client agrees to:</p>
          <ul>
            <li>Use equipment only for its intended purpose</li>
            <li>Operate equipment in accordance with manufacturer guidelines</li>
            <li>Not sublease or transfer equipment to third parties</li>
            <li>Maintain equipment in good working condition</li>
            <li>Report any damage or malfunction immediately</li>
          </ul>

          <h4>5. Client Responsibilities</h4>
          <p>The Client shall:</p>
          <ul>
            <li>Provide adequate power and suitable environment for equipment</li>
            <li>Ensure equipment is secured and protected from theft or damage</li>
            <li>Return equipment clean and in same condition as received</li>
            <li>Be present during delivery and pickup</li>
            <li>Not remove or alter equipment serial numbers or identification</li>
          </ul>

          <h4>6. Damage & Loss</h4>
          <p>The Client is liable for any loss, theft, or damage to equipment beyond normal wear and tear. Repair or replacement costs will be charged at current market rates.</p>
          {{#if damage_policy}}
          <p>{{damage_policy}}</p>
          {{/if}}
          {{#if security_deposit}}
          <p>The security deposit of {{security_deposit}} may be applied toward repair costs, with any balance invoiced separately if costs exceed the deposit.</p>
          {{/if}}

          <h4>7. Payment Terms</h4>
          <p>Payment is due as specified in the payment schedule. Late payments may incur a fee of {{late_fee_rate}} per {{late_fee_period}}.</p>
          {{#if payment_terms}}
          <p>{{payment_terms}}</p>
          {{/if}}

          <h4>8. Cancellation Policy</h4>
          {{#if cancellation_policy}}
          <p>{{cancellation_policy}}</p>
          {{else}}
          <ul>
            <li>More than 30 days before rental: Full refund minus processing fee</li>
            <li>15-30 days before rental: 50% refund</li>
            <li>Less than 15 days before rental: No refund</li>
          </ul>
          {{/if}}

          <h4>9. Insurance & Liability</h4>
          <p>The Client is responsible for obtaining adequate insurance coverage for the rented equipment. The Client agrees to indemnify and hold harmless the Company from any claims, damages, or liabilities arising from the use of the equipment.</p>
          {{#if insurance_requirements}}
          <p>Insurance Requirements: {{insurance_requirements}}</p>
          {{/if}}

          <h4>10. Force Majeure</h4>
          <p>Neither party shall be liable for delays or failures in performance resulting from acts beyond their reasonable control, including but not limited to acts of God, natural disasters, war, terrorism, labor disputes, or government restrictions.</p>

          <h4>11. Governing Law</h4>
          <p>This agreement shall be governed by the laws of {{governing_jurisdiction}}. Any disputes shall be resolved in the courts of {{governing_jurisdiction}}.</p>

          <h4>12. Entire Agreement</h4>
          <p>This contract constitutes the entire agreement between the parties and supersedes all prior negotiations, representations, or agreements. Modifications must be made in writing and signed by both parties.</p>

          {{/if}}
        </div>

        <!-- Special Conditions -->
        {{#if special_conditions}}
        <div class="special-conditions">
          <h3>Special Conditions</h3>
          {{special_conditions}}
        </div>
        {{/if}}

        <!-- Notes -->
        {{#if notes}}
        <div class="contract-notes">
          <h3>Additional Notes</h3>
          <p>{{notes}}</p>
        </div>
        {{/if}}

        <!-- Signatures -->
        <div class="contract-signatures">
          <h3>Agreement Acceptance</h3>
          <p>By signing below, both parties agree to the terms and conditions outlined in this contract.</p>

          {{#if signature_blocks}}
          {{signature_blocks}}
          {{else}}

          <div class="signature-block">
            <h4>Company Representative:</h4>
            <div class="signature-line">
              {{#if company_signature}}
              {{company_signature}}
              {{else}}
              <p>Signature: _______________________________</p>
              {{/if}}
            </div>
            <p>Name: {{authorized_signatory}}</p>
            <p>Title: {{signatory_title}}</p>
            <p>Date: {{signature_date}}</p>
          </div>

          <div class="signature-block">
            <h4>Client:</h4>
            <div class="signature-line">
              {{#if customer_signature}}
              {{customer_signature}}
              {{else}}
              <p>Signature: _______________________________</p>
              {{/if}}
            </div>
            <p>Name: {{customer_signatory}}</p>
            {{#if customer_title}}
            <p>Title: {{customer_title}}</p>
            {{/if}}
            <p>Date: {{customer_signature_date}}</p>
          </div>

          {{/if}}
        </div>

        <!-- Footer -->
        <div class="contract-footer">
          <p class="legal">{{legal_disclaimer}}</p>
          <p class="confidential">This document contains confidential information and is intended solely for the parties named above.</p>
        </div>
      </div>
    HTML
  end

  def self.default_packing_list_content
    <<~HTML
      <div class="packing-list">
        <!-- Company Header -->
        <div class="company-header">
          {{#if company_logo}}
          <img src="{{company_logo}}" alt="{{company_name}}" class="company-logo" />
          {{/if}}
          <h1>{{company_name}}</h1>
          <p>{{company_address}}</p>
          <p>{{company_email}} | {{company_phone}}</p>
          {{#if company_website}}
          <p>{{company_website}}</p>
          {{/if}}
        </div>

        <hr />

        <!-- Document Title & Metadata -->
        <h2>PACKING LIST</h2>
        <div class="packing-list-header">
          <div class="packing-list-meta">
            <p><strong>Packing List #:</strong> {{packing_list_number}}</p>
            <p><strong>Issue Date:</strong> {{issue_date}}</p>
            <p><strong>Booking #:</strong> {{booking_reference}}</p>
            {{#if invoice_number}}
            <p><strong>Invoice #:</strong> {{invoice_number}}</p>
            {{/if}}
            {{#if contract_number}}
            <p><strong>Contract #:</strong> {{contract_number}}</p>
            {{/if}}
            {{#if order_number}}
            <p><strong>Order #:</strong> {{order_number}}</p>
            {{/if}}
          </div>
        </div>

        <!-- Shipping Details -->
        <div class="shipping-details">
          <div class="ship-to">
            <h3>Ship To:</h3>
            <p><strong>{{customer_name}}</strong></p>
            {{#if customer_company}}
            <p>{{customer_company}}</p>
            {{/if}}
            <p>{{delivery_address}}</p>
            <p>{{customer_phone}}</p>
            <p>{{customer_email}}</p>
            {{#if delivery_contact}}
            <p><strong>Contact Person:</strong> {{delivery_contact}}</p>
            {{/if}}
          </div>

          <div class="delivery-info">
            <h3>Delivery Information:</h3>
            {{#if delivery_date}}
            <p><strong>Scheduled Delivery:</strong> {{delivery_date}}</p>
            {{/if}}
            {{#if delivery_time_window}}
            <p><strong>Time Window:</strong> {{delivery_time_window}}</p>
            {{/if}}
            {{#if pickup_date}}
            <p><strong>Scheduled Pickup:</strong> {{pickup_date}}</p>
            {{/if}}
            {{#if special_delivery_instructions}}
            <p><strong>Special Instructions:</strong> {{special_delivery_instructions}}</p>
            {{/if}}
          </div>
        </div>

        <!-- Rental Period -->
        {{#if rental_start_date}}
        <div class="rental-period">
          <h3>Rental Period</h3>
          <p><strong>Start:</strong> {{rental_start_date}}</p>
          <p><strong>End:</strong> {{rental_end_date}}</p>
          <p><strong>Duration:</strong> {{rental_duration}}</p>
          {{#if event_name}}
          <p><strong>Event:</strong> {{event_name}}</p>
          {{/if}}
        </div>
        {{/if}}

        <!-- Items to Pack -->
        <div class="packing-list-items">
          <h3>Items to Pack & Ship</h3>
          {{line_items_table}}

          {{#if total_items}}
          <div class="packing-summary">
            <p><strong>Total Items:</strong> {{total_items}}</p>
            <p><strong>Total Packages:</strong> {{total_packages}}</p>
            {{#if total_weight}}
            <p><strong>Total Weight:</strong> {{total_weight}}</p>
            {{/if}}
            {{#if total_volume}}
            <p><strong>Total Volume:</strong> {{total_volume}}</p>
            {{/if}}
          </div>
          {{/if}}
        </div>

        <!-- Special Items & Handling -->
        {{#if fragile_items}}
        <div class="special-handling">
          <h3>Special Handling Required</h3>
          <p><strong>Fragile Items:</strong> {{fragile_items}}</p>
        </div>
        {{/if}}

        {{#if high_value_items}}
        <div class="high-value-items">
          <h3>High-Value Items</h3>
          <p>{{high_value_items}}</p>
          <p class="insurance-note">⚠️ Insurance coverage applies</p>
        </div>
        {{/if}}

        {{#if assembly_required}}
        <div class="assembly-notes">
          <h3>Assembly/Installation Notes</h3>
          <p>{{assembly_required}}</p>
        </div>
        {{/if}}

        <!-- Accessories & Components -->
        {{#if accessories}}
        <div class="accessories">
          <h3>Accessories & Components</h3>
          {{accessories}}
        </div>
        {{/if}}

        <!-- Equipment Condition -->
        <div class="equipment-condition">
          <h3>Equipment Condition Checklist</h3>
          <table>
            <thead>
              <tr>
                <th>Item</th>
                <th>Condition</th>
                <th>Serial #</th>
                <th>Notes</th>
              </tr>
            </thead>
            <tbody>
              {{condition_checklist}}
            </tbody>
          </table>
        </div>

        <!-- Packing Verification -->
        <div class="packing-verification">
          <h3>Packing Verification</h3>
          <div class="verification-checklist">
            <p>☐ All items counted and verified</p>
            <p>☐ Equipment condition documented</p>
            <p>☐ Accessories and cables included</p>
            <p>☐ Fragile items properly protected</p>
            <p>☐ Packing materials adequate</p>
            <p>☐ Labels and documentation attached</p>
            {{#if custom_checklist}}
            {{custom_checklist}}
            {{/if}}
          </div>
        </div>

        <!-- Packing Staff -->
        <div class="packing-list-footer">
          <div class="packing-staff">
            <h3>Packing Team</h3>
            <div class="staff-signature">
              <p><strong>Packed By:</strong> {{packed_by}}</p>
              {{#if packed_signature}}
              <p>Signature: {{packed_signature}}</p>
              {{else}}
              <p>Signature: _______________________________</p>
              {{/if}}
              <p><strong>Date/Time:</strong> {{packed_date}}</p>
            </div>

            <div class="staff-signature">
              <p><strong>Verified By:</strong> {{verified_by}}</p>
              {{#if verified_signature}}
              <p>Signature: {{verified_signature}}</p>
              {{else}}
              <p>Signature: _______________________________</p>
              {{/if}}
              <p><strong>Date/Time:</strong> {{verified_date}}</p>
            </div>

            {{#if quality_check_by}}
            <div class="staff-signature">
              <p><strong>Quality Check:</strong> {{quality_check_by}}</p>
              {{#if quality_check_signature}}
              <p>Signature: {{quality_check_signature}}</p>
              {{else}}
              <p>Signature: _______________________________</p>
              {{/if}}
              <p><strong>Date/Time:</strong> {{quality_check_date}}</p>
            </div>
            {{/if}}
          </div>
        </div>

        <!-- Shipping Information -->
        {{#if shipping_method}}
        <div class="shipping-info">
          <h3>Shipping Details</h3>
          <p><strong>Shipping Method:</strong> {{shipping_method}}</p>
          {{#if tracking_number}}
          <p><strong>Tracking #:</strong> {{tracking_number}}</p>
          {{/if}}
          {{#if carrier}}
          <p><strong>Carrier:</strong> {{carrier}}</p>
          {{/if}}
          {{#if number_of_packages}}
          <p><strong>Number of Packages:</strong> {{number_of_packages}}</p>
          {{/if}}
        </div>
        {{/if}}

        <!-- Notes & Special Instructions -->
        {{#if notes}}
        <div class="packing-list-notes">
          <h3>Additional Notes</h3>
          <p>{{notes}}</p>
        </div>
        {{/if}}

        {{#if warehouse_location}}
        <div class="warehouse-info">
          <h3>Warehouse Information</h3>
          <p><strong>Location:</strong> {{warehouse_location}}</p>
          {{#if bay_number}}
          <p><strong>Bay/Aisle:</strong> {{bay_number}}</p>
          {{/if}}
        </div>
        {{/if}}

        <!-- Footer -->
        <div class="packing-list-disclaimer">
          <p class="legal">This packing list must accompany the shipment. All items must be verified upon delivery and return.</p>
          {{#if return_instructions}}
          <p><strong>Return Instructions:</strong> {{return_instructions}}</p>
          {{/if}}
        </div>
      </div>
    HTML
  end

  def self.default_delivery_note_content
    <<~HTML
      <div class="delivery-note">
        <!-- Company Header -->
        <div class="company-header">
          {{#if company_logo}}
          <img src="{{company_logo}}" alt="{{company_name}}" class="company-logo" />
          {{/if}}
          <h1>{{company_name}}</h1>
          <p>{{company_address}}</p>
          <p>{{company_email}} | {{company_phone}}</p>
          {{#if company_website}}
          <p>{{company_website}}</p>
          {{/if}}
          {{#if emergency_contact}}
          <p><strong>Emergency Contact:</strong> {{emergency_contact}}</p>
          {{/if}}
        </div>

        <hr />

        <!-- Document Title & Metadata -->
        <h2>DELIVERY NOTE</h2>
        <div class="delivery-note-header">
          <div class="delivery-note-meta">
            <p><strong>Delivery Note #:</strong> {{delivery_note_number}}</p>
            <p><strong>Issue Date:</strong> {{issue_date}}</p>
            <p><strong>Delivery Date:</strong> {{delivery_date}}</p>
            <p><strong>Booking #:</strong> {{booking_reference}}</p>
            {{#if invoice_number}}
            <p><strong>Invoice #:</strong> {{invoice_number}}</p>
            {{/if}}
            {{#if contract_number}}
            <p><strong>Contract #:</strong> {{contract_number}}</p>
            {{/if}}
            {{#if packing_list_number}}
            <p><strong>Packing List #:</strong> {{packing_list_number}}</p>
            {{/if}}
          </div>
        </div>

        <!-- Delivery Location Details -->
        <div class="delivery-location">
          <div class="deliver-to">
            <h3>Deliver To:</h3>
            <p><strong>{{customer_name}}</strong></p>
            {{#if customer_company}}
            <p>{{customer_company}}</p>
            {{/if}}
            <p>{{delivery_address}}</p>
            <p>Phone: {{customer_phone}}</p>
            <p>Email: {{customer_email}}</p>
          </div>

          <div class="delivery-contact">
            <h3>Delivery Contact:</h3>
            {{#if delivery_contact_name}}
            <p><strong>Contact:</strong> {{delivery_contact_name}}</p>
            {{/if}}
            {{#if delivery_contact_phone}}
            <p><strong>Phone:</strong> {{delivery_contact_phone}}</p>
            {{/if}}
            {{#if delivery_contact_email}}
            <p><strong>Email:</strong> {{delivery_contact_email}}</p>
            {{/if}}
            {{#if access_instructions}}
            <p><strong>Access Instructions:</strong> {{access_instructions}}</p>
            {{/if}}
            {{#if gate_code}}
            <p><strong>Gate/Access Code:</strong> {{gate_code}}</p>
            {{/if}}
          </div>
        </div>

        <!-- Delivery Schedule -->
        <div class="delivery-schedule">
          <h3>Delivery Schedule</h3>
          <p><strong>Scheduled Date:</strong> {{delivery_date}}</p>
          {{#if delivery_time_window}}
          <p><strong>Time Window:</strong> {{delivery_time_window}}</p>
          {{/if}}
          {{#if actual_delivery_time}}
          <p><strong>Actual Delivery Time:</strong> {{actual_delivery_time}}</p>
          {{/if}}
          {{#if estimated_duration}}
          <p><strong>Estimated Setup Time:</strong> {{estimated_duration}}</p>
          {{/if}}
          {{#if pickup_date}}
          <p><strong>Scheduled Pickup:</strong> {{pickup_date}}</p>
          {{/if}}
        </div>

        <!-- Rental Period -->
        {{#if rental_start_date}}
        <div class="rental-period">
          <h3>Rental Period</h3>
          <p><strong>Start:</strong> {{rental_start_date}}</p>
          <p><strong>End:</strong> {{rental_end_date}}</p>
          <p><strong>Duration:</strong> {{rental_duration}}</p>
          {{#if event_name}}
          <p><strong>Event:</strong> {{event_name}}</p>
          {{/if}}
        </div>
        {{/if}}

        <!-- Items Delivered -->
        <div class="delivery-items">
          <h3>Items Delivered</h3>
          {{line_items_table}}

          {{#if total_items}}
          <div class="delivery-summary">
            <p><strong>Total Items Delivered:</strong> {{total_items}}</p>
            {{#if total_packages}}
            <p><strong>Total Packages:</strong> {{total_packages}}</p>
            {{/if}}
          </div>
          {{/if}}
        </div>

        <!-- Equipment Condition on Delivery -->
        <div class="equipment-condition">
          <h3>Equipment Condition on Delivery</h3>
          <table>
            <thead>
              <tr>
                <th>Item</th>
                <th>Serial #</th>
                <th>Condition</th>
                <th>Notes</th>
              </tr>
            </thead>
            <tbody>
              {{condition_table}}
            </tbody>
          </table>
        </div>

        <!-- Setup & Installation -->
        {{#if setup_required}}
        <div class="setup-details">
          <h3>Setup & Installation</h3>
          <div class="setup-checklist">
            <p>☐ Equipment unpacked and inspected</p>
            <p>☐ Setup/installation completed</p>
            <p>☐ Equipment tested and operational</p>
            <p>☐ Safety demonstration provided</p>
            <p>☐ Operating instructions explained</p>
            <p>☐ Customer questions answered</p>
            {{#if custom_setup_steps}}
            {{custom_setup_steps}}
            {{/if}}
          </div>
          {{#if setup_notes}}
          <p><strong>Setup Notes:</strong> {{setup_notes}}</p>
          {{/if}}
        </div>
        {{/if}}

        <!-- Missing or Damaged Items -->
        {{#if missing_items}}
        <div class="issues">
          <h3>⚠️ Missing Items</h3>
          <p>{{missing_items}}</p>
        </div>
        {{/if}}

        {{#if damaged_items}}
        <div class="issues">
          <h3>⚠️ Damaged Items</h3>
          <p>{{damaged_items}}</p>
        </div>
        {{/if}}

        <!-- Special Instructions -->
        {{#if special_instructions}}
        <div class="special-instructions">
          <h3>Special Instructions</h3>
          <p>{{special_instructions}}</p>
        </div>
        {{/if}}

        <!-- Safety Information -->
        {{#if safety_warnings}}
        <div class="safety-info">
          <h3>⚠️ Safety Information</h3>
          {{safety_warnings}}
        </div>
        {{/if}}

        <!-- Operating Instructions -->
        {{#if operating_instructions}}
        <div class="operating-instructions">
          <h3>Operating Instructions</h3>
          {{operating_instructions}}
        </div>
        {{/if}}

        <!-- Delivery Team -->
        <div class="delivery-team">
          <h3>Delivery Team</h3>
          <div class="team-member">
            <p><strong>Driver/Delivered By:</strong> {{delivered_by}}</p>
            {{#if driver_phone}}
            <p><strong>Driver Phone:</strong> {{driver_phone}}</p>
            {{/if}}
            {{#if vehicle_info}}
            <p><strong>Vehicle:</strong> {{vehicle_info}}</p>
            {{/if}}
          </div>

          {{#if assistant_name}}
          <div class="team-member">
            <p><strong>Assistant:</strong> {{assistant_name}}</p>
          </div>
          {{/if}}

          {{#if technician_name}}
          <div class="team-member">
            <p><strong>Technician:</strong> {{technician_name}}</p>
          </div>
          {{/if}}
        </div>

        <!-- Delivery Verification -->
        <div class="delivery-verification">
          <h3>Delivery Verification</h3>
          <div class="verification-checklist">
            <p>☐ All items delivered as listed</p>
            <p>☐ Items inspected and in good condition</p>
            <p>☐ Setup completed satisfactorily</p>
            <p>☐ Operating instructions provided</p>
            <p>☐ Safety information reviewed</p>
            <p>☐ No visible damage or defects</p>
            <p>☐ Delivery location suitable</p>
            <p>☐ Customer accepts items</p>
          </div>
        </div>

        <!-- Customer Acceptance -->
        <div class="delivery-signature">
          <h3>Customer Acceptance</h3>
          <p>By signing below, I acknowledge that:</p>
          <ul>
            <li>I have received the above items in good condition</li>
            <li>All equipment has been inspected and tested</li>
            <li>Setup and operating instructions have been provided</li>
            <li>I understand my responsibilities as outlined in the rental agreement</li>
            <li>I will report any issues or damage immediately</li>
          </ul>

          <div class="signature-block">
            <p><strong>Received By:</strong> {{received_by}}</p>
            {{#if received_by_title}}
            <p><strong>Title:</strong> {{received_by_title}}</p>
            {{/if}}
            <div class="signature-line">
              {{#if customer_signature}}
              {{customer_signature}}
              {{else}}
              <p>Signature: _______________________________</p>
              {{/if}}
            </div>
            <p><strong>Date:</strong> {{signature_date}}</p>
            <p><strong>Time:</strong> {{signature_time}}</p>
          </div>

          <div class="signature-block">
            <p><strong>Delivered By:</strong> {{delivered_by}}</p>
            <div class="signature-line">
              {{#if driver_signature}}
              {{driver_signature}}
              {{else}}
              <p>Signature: _______________________________</p>
              {{/if}}
            </div>
            <p><strong>Date:</strong> {{delivery_completion_date}}</p>
            <p><strong>Time:</strong> {{delivery_completion_time}}</p>
          </div>
        </div>

        <!-- Additional Notes -->
        {{#if notes}}
        <div class="delivery-notes">
          <h3>Additional Notes</h3>
          <p>{{notes}}</p>
        </div>
        {{/if}}

        <!-- Photos & Documentation -->
        {{#if delivery_photos}}
        <div class="delivery-documentation">
          <h3>Delivery Photos</h3>
          {{delivery_photos}}
        </div>
        {{/if}}

        <!-- Return Instructions -->
        <div class="return-instructions">
          <h3>Important: Pickup/Return Information</h3>
          <p><strong>Scheduled Pickup Date:</strong> {{pickup_date}}</p>
          {{#if pickup_instructions}}
          <p>{{pickup_instructions}}</p>
          {{else}}
          <ul>
            <li>Equipment must be ready for pickup at scheduled time</li>
            <li>Items should be clean and in same condition as delivered</li>
            <li>All accessories and components must be included</li>
            <li>Contact us 24 hours before pickup if you need to reschedule</li>
          </ul>
          {{/if}}
          <p><strong>Questions or Issues?</strong> Contact {{company_phone}} or {{company_email}}</p>
        </div>

        <!-- Footer -->
        <div class="delivery-note-footer">
          <p class="legal">This delivery note must be retained for your records. A copy will be kept on file.</p>
          <p class="thank-you"><strong>Thank you for choosing {{company_name}}!</strong></p>
        </div>
      </div>
    HTML
  end

  def self.default_receipt_content
    <<~HTML
      <div class="receipt">
        <!-- Company Header -->
        <div class="company-header">
          {{#if company_logo}}
          <img src="{{company_logo}}" alt="{{company_name}}" class="company-logo" />
          {{/if}}
          <h1>{{company_name}}</h1>
          <p>{{company_address}}</p>
          <p>{{company_email}} | {{company_phone}}</p>
          {{#if company_website}}
          <p>{{company_website}}</p>
          {{/if}}
          {{#if company_tax_id}}
          <p>Tax ID: {{company_tax_id}}</p>
          {{/if}}
        </div>

        <hr />

        <!-- Document Title & Metadata -->
        <h2>PAYMENT RECEIPT</h2>
        <div class="receipt-header">
          <div class="receipt-meta">
            <p><strong>Receipt #:</strong> {{receipt_number}}</p>
            <p><strong>Receipt Date:</strong> {{issue_date}}</p>
            <p><strong>Payment Date:</strong> {{payment_date}}</p>
            {{#if payment_time}}
            <p><strong>Payment Time:</strong> {{payment_time}}</p>
            {{/if}}
            {{#if transaction_id}}
            <p><strong>Transaction ID:</strong> {{transaction_id}}</p>
            {{/if}}
            {{#if booking_reference}}
            <p><strong>Booking #:</strong> {{booking_reference}}</p>
            {{/if}}
            {{#if invoice_number}}
            <p><strong>Invoice #:</strong> {{invoice_number}}</p>
            {{/if}}
          </div>
        </div>

        <!-- Payment Information -->
        <div class="payment-info-box">
          <h3>Payment Received</h3>
          <p class="amount-paid"><strong>Amount Paid: {{amount}}</strong></p>
          <p><strong>Payment Method:</strong> {{payment_method}}</p>
          {{#if payment_reference}}
          <p><strong>Reference #:</strong> {{payment_reference}}</p>
          {{/if}}
          {{#if check_number}}
          <p><strong>Check #:</strong> {{check_number}}</p>
          {{/if}}
          {{#if card_last_four}}
          <p><strong>Card:</strong> **** **** **** {{card_last_four}}</p>
          {{/if}}
          {{#if authorization_code}}
          <p><strong>Authorization Code:</strong> {{authorization_code}}</p>
          {{/if}}
        </div>

        <!-- Customer Details -->
        <div class="customer-details">
          <h3>Received From:</h3>
          <p><strong>{{customer_name}}</strong></p>
          {{#if customer_company}}
          <p>{{customer_company}}</p>
          {{/if}}
          {{#if customer_tax_id}}
          <p>Tax ID: {{customer_tax_id}}</p>
          {{/if}}
          <p>{{customer_address}}</p>
          <p>Email: {{customer_email}}</p>
          <p>Phone: {{customer_phone}}</p>
        </div>

        <!-- Rental Information -->
        {{#if rental_start_date}}
        <div class="rental-info">
          <h3>Rental Details</h3>
          <p><strong>Rental Period:</strong> {{rental_start_date}} to {{rental_end_date}}</p>
          <p><strong>Duration:</strong> {{rental_duration}}</p>
          {{#if event_name}}
          <p><strong>Event:</strong> {{event_name}}</p>
          {{/if}}
        </div>
        {{/if}}

        <!-- Payment Breakdown -->
        <div class="receipt-breakdown">
          <h3>Payment Breakdown</h3>
          <table>
            {{#if subtotal}}
            <tr>
              <td>Subtotal:</td>
              <td>{{subtotal}}</td>
            </tr>
            {{/if}}
            {{#if discount}}
            <tr>
              <td>Discount:</td>
              <td>-{{discount}}</td>
            </tr>
            {{/if}}
            {{#if delivery_fee}}
            <tr>
              <td>Delivery Fee:</td>
              <td>{{delivery_fee}}</td>
            </tr>
            {{/if}}
            {{#if tax}}
            <tr>
              <td>Tax:</td>
              <td>{{tax}}</td>
            </tr>
            {{/if}}
            <tr class="total-row">
              <td><strong>Total Due:</strong></td>
              <td><strong>{{total_due}}</strong></td>
            </tr>
          </table>
        </div>

        <!-- Payment Application -->
        <div class="payment-application">
          <h3>Payment Application</h3>
          <table>
            {{#if previous_payments}}
            <tr>
              <td>Previous Payments:</td>
              <td>{{previous_payments}}</td>
            </tr>
            {{/if}}
            <tr class="payment-row">
              <td><strong>This Payment:</strong></td>
              <td><strong>{{amount}}</strong></td>
            </tr>
            <tr>
              <td>Total Paid:</td>
              <td>{{total_paid}}</td>
            </tr>
            <tr class="balance-row">
              <td><strong>Balance Remaining:</strong></td>
              <td><strong>{{balance}}</strong></td>
            </tr>
          </table>
        </div>

        <!-- Payment Allocation -->
        {{#if payment_allocation}}
        <div class="payment-allocation">
          <h3>Payment Allocated To:</h3>
          {{payment_allocation}}
        </div>
        {{/if}}

        <!-- Payment History -->
        {{#if payment_history}}
        <div class="payment-history">
          <h3>Payment History</h3>
          <table>
            <thead>
              <tr>
                <th>Date</th>
                <th>Receipt #</th>
                <th>Method</th>
                <th>Amount</th>
              </tr>
            </thead>
            <tbody>
              {{payment_history}}
            </tbody>
          </table>
        </div>
        {{/if}}

        <!-- Items/Services Paid For -->
        {{#if line_items}}
        <div class="receipt-items">
          <h3>Items/Services Paid For</h3>
          {{line_items_table}}
        </div>
        {{/if}}

        <!-- Next Payment Due -->
        {{#if next_payment_due}}
        <div class="next-payment">
          <h3>Next Payment</h3>
          <p><strong>Amount Due:</strong> {{next_payment_amount}}</p>
          <p><strong>Due Date:</strong> {{next_payment_date}}</p>
          {{#if payment_schedule}}
          <p>{{payment_schedule}}</p>
          {{/if}}
        </div>
        {{/if}}

        <!-- Refund Policy -->
        {{#if refund_policy}}
        <div class="refund-policy">
          <h3>Refund Policy</h3>
          <p>{{refund_policy}}</p>
        </div>
        {{/if}}

        <!-- Tax Information -->
        {{#if tax_breakdown}}
        <div class="tax-details">
          <h3>Tax Details</h3>
          {{tax_breakdown}}
        </div>
        {{/if}}

        <!-- Payment Notes -->
        {{#if notes}}
        <div class="receipt-notes">
          <h3>Payment Notes</h3>
          <p>{{notes}}</p>
        </div>
        {{/if}}

        <!-- Special Instructions -->
        {{#if special_instructions}}
        <div class="special-instructions">
          <h3>Special Instructions</h3>
          <p>{{special_instructions}}</p>
        </div>
        {{/if}}

        <!-- Payment Processed By -->
        {{#if processed_by}}
        <div class="processed-by">
          <p><strong>Payment Processed By:</strong> {{processed_by}}</p>
          {{#if processed_location}}
          <p><strong>Location:</strong> {{processed_location}}</p>
          {{/if}}
        </div>
        {{/if}}

        <!-- Contact Information -->
        <div class="contact-info">
          <h3>Questions About This Payment?</h3>
          <p>Contact us at {{company_phone}} or {{company_email}}</p>
          {{#if accounts_receivable_contact}}
          <p><strong>Accounts Receivable:</strong> {{accounts_receivable_contact}}</p>
          {{/if}}
          {{#if business_hours}}
          <p><strong>Business Hours:</strong> {{business_hours}}</p>
          {{/if}}
        </div>

        <!-- Receipt Footer -->
        <div class="receipt-footer">
          <h3>Important Information</h3>
          <ul>
            <li>This is an official receipt for your payment</li>
            <li>Please retain this receipt for your records</li>
            <li>This receipt serves as proof of payment</li>
            {{#if tax_deductible}}
            <li>This payment may be tax deductible - consult your tax advisor</li>
            {{/if}}
          </ul>

          <p class="thank-you"><strong>Thank you for your payment!</strong></p>
          {{#if company_slogan}}
          <p><em>{{company_slogan}}</em></p>
          {{/if}}

          <p class="legal">{{legal_disclaimer}}</p>

          {{#if payment_confirmation}}
          <div class="confirmation-box">
            <p>✓ Payment Confirmed</p>
            <p>A confirmation email has been sent to {{customer_email}}</p>
          </div>
          {{/if}}
        </div>

        <!-- Verification & Authenticity -->
        <div class="receipt-verification">
          {{#if digital_signature}}
          <p class="digital-signature">Digital Signature: {{digital_signature}}</p>
          {{/if}}
          {{#if verification_code}}
          <p class="verification-code">Verification Code: {{verification_code}}</p>
          {{/if}}
          <p class="authenticity">This receipt was generated electronically and is valid without signature.</p>
          {{#if receipt_url}}
          <p><strong>View Online:</strong> {{receipt_url}}</p>
          {{/if}}
        </div>
      </div>
    HTML
  end
end

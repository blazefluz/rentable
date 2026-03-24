# app/services/tax_calculation_service.rb
class TaxCalculationService
  attr_reader :booking, :client, :line_items, :errors

  def initialize(booking)
    @booking = booking
    @client = booking.client
    @line_items = booking.booking_line_items
    @errors = []
  end

  # Calculate all taxes for a booking
  # Returns hash with tax breakdown
  def calculate
    return failure('No booking provided') unless @booking
    return success_no_tax if @client&.tax_exempt?

    # Get product taxes from line items
    product_taxes = calculate_product_taxes

    # Get customer tax rate
    customer_tax_rate = @client&.effective_tax_rate || @booking.default_tax_rate

    # Calculate customer tax based on application method
    customer_tax = if customer_tax_rate
      calculate_customer_tax(product_taxes, customer_tax_rate)
    else
      { total_cents: 0, breakdown: [] }
    end

    # Combine all taxes
    total_tax_cents = case customer_tax_rate&.application_method
    when 'replace'
      # Replace: ignore product taxes, use only customer tax
      customer_tax[:total_cents]
    when 'compound'
      # Compound: customer tax includes product taxes
      customer_tax[:total_cents]
    else
      # Add_to (default): sum product + customer taxes
      product_taxes[:total_cents] + customer_tax[:total_cents]
    end

    success(
      total_tax_cents: total_tax_cents,
      product_taxes: product_taxes,
      customer_tax: customer_tax,
      application_method: customer_tax_rate&.application_method || 'add_to',
      tax_exempt: false
    )
  rescue => e
    failure("Tax calculation failed: #{e.message}")
  end

  private

  def calculate_product_taxes
    taxes_by_line_item = []
    total_cents = 0

    @line_items.each do |line_item|
      next unless line_item.bookable.respond_to?(:effective_tax_rate)
      next unless line_item.bookable.taxable?

      tax_rate = line_item.bookable.effective_tax_rate
      next unless tax_rate

      # Calculate line total using canonical model method
      line_subtotal_cents = line_item.line_total.cents

      tax_amount_cents = tax_rate.calculate_total_with_components(
        line_subtotal_cents,
        line_item.price_currency || 'USD'
      )

      taxes_by_line_item << {
        line_item_id: line_item.id,
        product_name: line_item.bookable.name,
        tax_rate_name: tax_rate.name,
        tax_rate: tax_rate.display_rate,
        subtotal_cents: line_subtotal_cents,
        tax_amount_cents: tax_amount_cents,
        breakdown: tax_rate.tax_breakdown(line_subtotal_cents, line_item.price_currency || 'USD')
      }

      total_cents += tax_amount_cents
    end

    {
      total_cents: total_cents,
      breakdown: taxes_by_line_item
    }
  end

  def calculate_customer_tax(product_taxes, customer_tax_rate)
    return { total_cents: 0, breakdown: [] } unless customer_tax_rate

    # Calculate base amount depending on application method
    base_amount_cents = case customer_tax_rate.application_method
    when 'compound'
      # Compound: tax on (subtotal + product taxes)
      booking_subtotal_cents + product_taxes[:total_cents]
    else
      # Add_to or Replace: tax on subtotal only
      booking_subtotal_cents
    end

    tax_amount_cents = customer_tax_rate.calculate_total_with_components(
      base_amount_cents,
      @booking.grand_total_currency || 'USD'
    )

    {
      total_cents: tax_amount_cents,
      tax_rate_name: customer_tax_rate.name,
      tax_rate: customer_tax_rate.display_rate,
      base_amount_cents: base_amount_cents,
      breakdown: customer_tax_rate.tax_breakdown(base_amount_cents, @booking.grand_total_currency || 'USD')
    }
  end

  def booking_subtotal_cents
    @line_items.sum { |li| li.line_total.cents }
  end

  def success(data = {})
    OpenStruct.new(
      success?: true,
      errors: [],
      **data
    )
  end

  def success_no_tax
    OpenStruct.new(
      success?: true,
      errors: [],
      total_tax_cents: 0,
      product_taxes: { total_cents: 0, breakdown: [] },
      customer_tax: { total_cents: 0, breakdown: [] },
      application_method: 'none',
      tax_exempt: true,
      tax_exempt_reason: @client&.tax_exempt_reason
    )
  end

  def failure(message)
    @errors << message
    OpenStruct.new(
      success?: false,
      errors: @errors,
      total_tax_cents: 0,
      product_taxes: { total_cents: 0, breakdown: [] },
      customer_tax: { total_cents: 0, breakdown: [] }
    )
  end
end

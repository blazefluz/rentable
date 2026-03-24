require 'prawn'
require 'prawn/table'

class QuotePdfGenerator
  def initialize(quote)
    @quote = quote
    @booking = quote.booking
    @pdf = Prawn::Document.new
  end

  def generate
    add_header
    add_quote_details
    add_line_items_table
    add_totals
    add_terms
    add_footer

    @pdf.render
  end

  private

  def add_header
    @pdf.text "QUOTATION", size: 30, style: :bold, align: :center
    @pdf.move_down 10
    @pdf.text "Rentable", size: 20, align: :center
    @pdf.move_down 5
    @pdf.text "Professional Equipment Rental", size: 12, align: :center
    @pdf.move_down 20
  end

  def add_quote_details
    @pdf.text "Quote #: #{@quote.quote_number}", size: 14, style: :bold
    @pdf.move_down 5

    details = [
      ["Quote Date:", Time.current.strftime("%B %d, %Y")],
      ["Valid Until:", @quote.valid_until.strftime("%B %d, %Y")],
      ["Customer:", @booking.customer_name],
      ["Email:", @booking.customer_email],
      ["Phone:", @booking.customer_phone],
      ["Rental Period:", "#{@booking.start_date.strftime("%b %d, %Y")} - #{@booking.end_date.strftime("%b %d, %Y")}"],
      ["Duration:", "#{@booking.rental_days} days"]
    ]

    if @booking.client
      details << ["Client:", @booking.client.name]
    end

    if @booking.venue_location
      details << ["Venue:", @booking.venue_location.name]
    end

    @pdf.table(details, cell_style: { borders: [] }) do
      column(0).font_style = :bold
      column(0).width = 120
    end

    @pdf.move_down 20
  end

  def add_line_items_table
    @pdf.text "Proposed Items", size: 16, style: :bold
    @pdf.move_down 10

    table_data = [["Item", "Qty", "Days", "Rate/Day", "Subtotal", "Discount", "Total"]]

    @booking.booking_line_items.each do |item|
      discount_text = item.discount_percent > 0 ? "#{item.discount_percent}%" : "-"

      table_data << [
        item.bookable.name,
        item.quantity.to_s,
        item.days.to_s,
        item.price.format,
        Money.new(item.price_cents * item.quantity * item.days, item.price_currency).format,
        discount_text,
        item.line_total.format
      ]
    end

    @pdf.table(table_data, header: true, width: @pdf.bounds.width) do
      row(0).font_style = :bold
      row(0).background_color = 'EEEEEE'
      columns(1..6).align = :right
      self.row_colors = ['FFFFFF', 'F9F9F9']
      self.column_widths = [200, 40, 40, 70, 80, 60, 80]
    end

    @pdf.move_down 20
  end

  def add_totals
    summary_data = [
      ["Subtotal:", @quote.subtotal.format],
      ["Tax:", @quote.tax.format],
      ["Total:", @quote.total.format]
    ]

    @pdf.table(summary_data, position: :right, width: 250) do
      column(0).font_style = :bold
      column(1).align = :right
      row(2).font_style = :bold
      row(2).size = 14
      row(2).background_color = '4CAF50'
      row(2).text_color = 'FFFFFF'
    end

    @pdf.move_down 20
  end

  def add_terms
    @pdf.move_down 10

    if @quote.terms.present?
      @pdf.text "Terms & Conditions", style: :bold, size: 14
      @pdf.move_down 5
      @pdf.text @quote.terms, size: 10, align: :justify
      @pdf.move_down 10
    end

    if @quote.notes.present?
      @pdf.text "Notes:", style: :bold
      @pdf.text @quote.notes, size: 10
      @pdf.move_down 10
    end
  end

  def add_footer
    @pdf.move_down 20

    # Validity notice
    @pdf.text "This quote is valid until #{@quote.valid_until.strftime('%B %d, %Y')}",
              align: :center,
              style: :italic,
              size: 10

    @pdf.move_down 10
    @pdf.text "Thank you for considering our services!", align: :center, style: :italic

    @pdf.move_down 10

    # Add page numbers
    page_count = @pdf.page_count
    @pdf.number_pages "Page <page> of #{page_count}",
                     at: [@pdf.bounds.right - 150, 0],
                     width: 150,
                     align: :right,
                     size: 10
  end
end

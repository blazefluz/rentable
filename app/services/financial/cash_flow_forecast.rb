module Financial
  # Projects expected cash inflows and outflows for the next 30/60/90 days.
  #
  # Inflows:
  #   - Confirmed/paid bookings starting within the forecast window (high confidence)
  #   - Outstanding invoices due within the window, probability-weighted by aging bucket
  #
  # Outflows:
  #   - Scheduled maintenance jobs with cost estimates within the window
  #
  class CashFlowForecast
    # Industry-standard collection probability by aging bucket
    COLLECTION_RATES = {
      'current'      => 1.00,
      'days_0_30'    => 0.90,
      'days_31_60'   => 0.75,
      'days_61_90'   => 0.60,
      'days_90_plus' => 0.25
    }.freeze

    def initialize(company:, horizon_days: 30)
      @company = company
      @horizon_days = horizon_days.to_i.clamp(1, 365)
      @today = Date.today
      @end_date = @today + @horizon_days.days
    end

    def forecast
      rental_revenue  = forecast_rental_revenue
      invoice_collections = forecast_invoice_collections
      maintenance_costs = forecast_maintenance_costs

      total_inflows = rental_revenue[:total_cents] + invoice_collections[:expected_cents]
      total_outflows = maintenance_costs[:total_cents]

      {
        generated_at: Time.current,
        horizon_days: @horizon_days,
        period: {
          start_date: @today,
          end_date: @end_date
        },
        summary: {
          total_expected_inflows_cents: total_inflows,
          total_expected_inflows_formatted: format_money(total_inflows),
          total_expected_outflows_cents: total_outflows,
          total_expected_outflows_formatted: format_money(total_outflows),
          projected_net_cents: total_inflows - total_outflows,
          projected_net_formatted: format_money(total_inflows - total_outflows)
        },
        weekly_breakdown: build_weekly_breakdown(rental_revenue, invoice_collections, maintenance_costs),
        components: {
          rental_revenue: rental_revenue,
          invoice_collections: invoice_collections,
          maintenance_costs: maintenance_costs
        }
      }
    end

    private

    # Confirmed/paid bookings starting in the forecast window.
    # Revenue is recognised on start_date (cash is expected when rental begins).
    def forecast_rental_revenue
      bookings = Booking.confirmed_or_paid
                        .where(deleted: false)
                        .where(start_date: @today..@end_date)

      total_cents = bookings.sum(:total_price_cents)

      by_week = bookings.each_with_object(Hash.new(0)) do |booking, hash|
        hash[week_key(booking.start_date)] += booking.total_price_cents
      end

      {
        total_cents: total_cents,
        total_formatted: format_money(total_cents),
        booking_count: bookings.count,
        by_week: format_weekly(by_week),
        confidence: 'high',
        note: 'Based on confirmed and paid bookings starting in the forecast window'
      }
    end

    # Outstanding invoices due within the forecast window, weighted by aging bucket.
    def forecast_invoice_collections
      invoices = Invoice
        .active
        .where('due_date BETWEEN ? AND ?', @today, @end_date)
        .where(status: [
          Invoice.statuses[:sent],
          Invoice.statuses[:viewed],
          Invoice.statuses[:partially_paid],
          Invoice.statuses[:overdue]
        ])
        .includes(:booking)

      face_value_cents = 0
      expected_cents = 0

      by_week_face  = Hash.new(0)
      by_week_expected = Hash.new(0)

      invoices.each do |invoice|
        rate = collection_rate_for(invoice)
        weighted = (invoice.balance_cents * rate).to_i

        face_value_cents += invoice.balance_cents
        expected_cents   += weighted

        week = week_key(invoice.due_date || @today)
        by_week_face[week]     += invoice.balance_cents
        by_week_expected[week] += weighted
      end

      {
        invoice_count: invoices.length,
        face_value_cents: face_value_cents,
        face_value_formatted: format_money(face_value_cents),
        expected_cents: expected_cents,
        expected_formatted: format_money(expected_cents),
        by_week: format_weekly(by_week_expected),
        confidence: 'medium',
        note: 'Probability-weighted by aging: current=100%, 0-30d=90%, 31-60d=75%, 61-90d=60%, 90d+=25%'
      }
    end

    # Scheduled maintenance jobs with estimated costs within the forecast window.
    def forecast_maintenance_costs
      jobs = MaintenanceJob
        .where(company_id: @company.id)
        .where(status: [0, 1])  # pending=0, in_progress=1 — avoids enum dependency
        .where('scheduled_date BETWEEN ? AND ?', @today, @end_date)
        .where(deleted: [nil, false])

      total_cents = jobs.sum(:cost_cents).to_i

      by_week = jobs.each_with_object(Hash.new(0)) do |job, hash|
        scheduled = job.scheduled_date.is_a?(Date) ? job.scheduled_date : job.scheduled_date.to_date
        hash[week_key(scheduled)] += job.cost_cents.to_i
      end

      {
        job_count: jobs.count,
        total_cents: total_cents,
        total_formatted: format_money(total_cents),
        by_week: format_weekly(by_week),
        confidence: 'medium',
        note: 'Based on scheduled maintenance jobs with estimated costs'
      }
    end

    def build_weekly_breakdown(rental_revenue, invoice_collections, maintenance_costs)
      weeks = []
      current = @today.beginning_of_week

      while current <= @end_date
        week_end   = [current.end_of_week, @end_date].min
        week_label = "#{current.strftime('%b %-d')} - #{week_end.strftime('%b %-d')}"
        key        = current.to_s

        inflows  = rental_revenue.dig(:by_week, key, :cents).to_i +
                   invoice_collections.dig(:by_week, key, :cents).to_i
        outflows = maintenance_costs.dig(:by_week, key, :cents).to_i
        net      = inflows - outflows

        weeks << {
          week_start: current,
          week_end: week_end,
          label: week_label,
          inflows_cents: inflows,
          inflows_formatted: format_money(inflows),
          outflows_cents: outflows,
          outflows_formatted: format_money(outflows),
          net_cents: net,
          net_formatted: format_money(net)
        }

        current += 1.week
      end

      weeks
    end

    def collection_rate_for(invoice)
      bucket = invoice.booking&.aging_bucket
      COLLECTION_RATES.fetch(bucket.to_s, 1.0)
    end

    # Returns the Monday of the week for a given date as a String key
    def week_key(date)
      date.beginning_of_week.to_s
    end

    # Converts a { "2026-03-23" => cents } hash into
    # { "2026-03-23" => { cents: N, formatted: "$X" } }
    def format_weekly(by_week_hash)
      by_week_hash.transform_values { |cents| { cents: cents, formatted: format_money(cents) } }
    end

    def format_money(cents)
      currency = @company.try(:default_currency) || 'USD'
      Money.new(cents.to_i, currency).format
    end
  end
end

class DocumentNumberSequence < ApplicationRecord
  # Tenant scoping
  default_scope { where(company_id: ActsAsTenant.current_tenant&.id) if ActsAsTenant.current_tenant.present? }

  # Tenant association
  belongs_to :company

  # Enums
  enum :sequence_type, {
    invoice: 0,
    quote: 1,
    contract: 2,
    packing_list: 3,
    delivery_note: 4,
    receipt: 5
  }, prefix: true

  # Validations
  validates :sequence_type, presence: true, uniqueness: { scope: :company_id }
  validates :current_number, numericality: { only_integer: true, greater_than: 0 }
  validates :format_pattern, presence: true

  # Callbacks
  after_initialize :set_defaults, if: :new_record?

  # Class methods
  def self.initialize_for_company(company)
    sequence_types.keys.map do |sequence_type|
      find_or_create_for_company(company: company, sequence_type: sequence_type)
    end
  end

  def self.find_or_create_for_company(company:, sequence_type:)
    find_or_create_by!(company: company, sequence_type: sequence_type) do |seq|
      seq.prefix = default_prefix_for(sequence_type)
      seq.format_pattern = default_format_for(sequence_type)
      seq.current_number = 1
      seq.year_reset = false
    end
  end

  def self.default_prefix_for(sequence_type)
    case sequence_type.to_sym
    when :invoice then 'INV-'
    when :quote then 'QUO-'
    when :contract then 'CON-'
    when :packing_list then 'PKL-'
    when :delivery_note then 'DN-'
    when :receipt then 'REC-'
    else ''
    end
  end

  def self.default_format_for(sequence_type)
    '{prefix}{year}-{number:5}'
  end

  # Instance methods
  def next_number
    reset_if_needed!

    with_lock do
      number = current_number
      increment!(:current_number)
      format_number(number)
    end
  end

  def format_number(number)
    result = format_pattern.dup

    # Replace {prefix}
    result.gsub!('{prefix}', prefix)

    # Replace {year}
    result.gsub!('{year}', Time.current.year.to_s)

    # Replace {year:2}
    result.gsub!('{year:2}', Time.current.year.to_s[-2..-1])

    # Replace {month}
    result.gsub!('{month}', Time.current.month.to_s.rjust(2, '0'))

    # Replace {number} or {number:X} (X = padding)
    if result.include?('{number:')
      result.gsub!(/\{number:(\d+)\}/) do |match|
        padding = $1.to_i
        number.to_s.rjust(padding, '0')
      end
    else
      result.gsub!('{number}', number.to_s)
    end

    result
  end

  def preview_next_number
    format_number(current_number)
  end

  def reset_sequence!(new_number = 1)
    update!(current_number: new_number)
  end

  private

  def set_defaults
    self.prefix ||= self.class.default_prefix_for(sequence_type) if sequence_type
    self.format_pattern ||= self.class.default_format_for(sequence_type) if sequence_type
    self.current_number ||= 1
    self.year_reset = false if year_reset.nil?
  end

  def reset_if_needed!
    return unless year_reset?

    current_year = Time.current.year
    last_reset_year = updated_at&.year

    if last_reset_year && last_reset_year < current_year
      reset_sequence!
    end
  end
end

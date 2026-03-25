class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # UUID PKs are not time-sortable; use created_at for consistent default ordering.
  self.implicit_order_column = "created_at"
end

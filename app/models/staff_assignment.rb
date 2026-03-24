class StaffAssignment < ApplicationRecord
  belongs_to :staff_role
  belongs_to :user
  belongs_to :booking

  enum :status, {
    assigned: 0,
    confirmed: 1,
    in_progress: 2,
    completed: 3,
    cancelled: 4
  }

  scope :active, -> { where(deleted: [false, nil]) }
  scope :current_assignments, -> { where(status: [:assigned, :confirmed, :in_progress]) }

  validates :user_id, presence: true
  validates :staff_role_id, presence: true
  validates :booking_id, presence: true
  validates :user_id, uniqueness: {
    scope: [:staff_role_id, :booking_id],
    conditions: -> { where(deleted: [false, nil]) },
    message: 'is already assigned to this role for this booking'
  }

  after_initialize :set_defaults
  after_create :update_staff_role_filled_count
  after_save :update_staff_role_filled_count, if: :saved_change_to_deleted?

  def confirm!
    update!(status: :confirmed)
  end

  def start!
    update!(status: :in_progress)
  end

  def complete!
    update!(status: :completed)
  end

  def cancel!
    update!(status: :cancelled)
  end

  def soft_delete!
    update(deleted: true)
  end

  private

  def set_defaults
    self.deleted ||= false
    self.status ||= :assigned
  end

  def update_staff_role_filled_count
    staff_role.update_column(:filled_count, staff_role.staff_assignments.active.count)
  end
end

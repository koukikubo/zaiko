# 店舗（＝システム共通設定、FR-23）。営業日の区切り・定休日・小数の扱いを持つ。
class Store < ApplicationRecord
  include Audited

  WEEKDAYS = (0..6)

  # 「毎日 4:00」という時刻そのものなので、タイムゾーンで変換しない
  self.skip_time_zone_conversion_for_attributes = [ :business_day_start ]

  has_many :staffs, dependent: :restrict_with_exception
  has_many :devices, dependent: :restrict_with_exception
  has_many :code_types, dependent: :restrict_with_exception
  has_many :code_values, dependent: :restrict_with_exception
  has_many :item_categories, dependent: :restrict_with_exception
  has_many :stock_locations, dependent: :restrict_with_exception
  has_many :items, dependent: :restrict_with_exception
  has_many :stock_location_items, dependent: :restrict_with_exception
  has_many :suppliers, dependent: :restrict_with_exception
  has_many :supplier_items, dependent: :restrict_with_exception

  validates :code, presence: true, length: { maximum: 30 }, uniqueness: true
  validates :name, presence: true, length: { maximum: 150 }
  validates :business_day_start, presence: true
  validates :decimal_enabled, :active, inclusion: { in: [ true, false ] }
  validates :decimal_places, numericality: { only_integer: true, in: 0..3 }
  validate :time_zone_must_exist
  validate :closed_wdays_must_be_weekdays

  private

  def time_zone_must_exist
    errors.add(:time_zone, :inclusion) if ActiveSupport::TimeZone[time_zone.to_s].nil?
  end

  def closed_wdays_must_be_weekdays
    valid = closed_wdays.is_a?(Array) && closed_wdays.all? { |day| WEEKDAYS.cover?(day) }
    return errors.add(:closed_wdays, :inclusion) unless valid

    # 営業日が1日もないと、届く日（次の営業日）が決まらない
    errors.add(:closed_wdays, :all_closed) if (WEEKDAYS.to_a - closed_wdays).empty?
  end
end

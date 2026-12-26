# 入力された数の小数の桁が、決まりより多くないかを確かめる（FR-23、architecture-policies.md §8）。
#   validates :par_quantity, decimal_places: -> { it.item&.base_unit }  # 単位の決まりに従う
#   validates :unit_price, decimal_places: 2
# DB の列は多すぎる桁を黙って丸めるので、丸める前の値で確かめる。
# 設定を変えた後でも古い記録を保存できるよう、変えた値だけを調べる。
class DecimalPlacesValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    entered = BigDecimal(record.read_attribute_before_type_cast(attribute).to_s, exception: false)
    return if value.nil? || entered.nil? || entered == record.attribute_in_database(attribute)

    limit = options[:with]
    limit = limit.call(record)&.quantity_places if limit.respond_to?(:call)
    record.errors.add(attribute, :too_many_decimals, count: limit) if limit && entered.scale > limit
  end
end

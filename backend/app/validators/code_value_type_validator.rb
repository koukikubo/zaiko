# 選択肢が、決まった基本コードのものであることを確かめる。
#   validates :location_type, code_value_type: CodeType::LOCATION_TYPE
# 外部キーは「同じ店舗の選択肢」までしか守れないので、どの基本コードかはここで守る。
class CodeValueTypeValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    return if value.nil?

    record.errors.add(attribute, :wrong_code_type) unless value.code_type&.code == options[:with]
  end
end

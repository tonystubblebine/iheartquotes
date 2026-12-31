class Tagging < ApplicationRecord
  belongs_to :quote
  belongs_to :tag

  validates :tag_id, uniqueness: { scope: :quote_id }
end

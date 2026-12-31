class Heart < ApplicationRecord
  belongs_to :quote, counter_cache: :score
end

# A daily cap on embeddings computed for visitors' text (the MCP server's "find quotes by meaning"
# tool), so a burst of traffic cannot run up the embedding bill. Kept in the database so it
# survives restarts and is shared by every machine. The day is the UTC day.
class EmbeddingUsage < ApplicationRecord
  TODAY = "(now() AT TIME ZONE 'utc')::date".freeze

  class << self
    def limit
      Rails.configuration.x.embedding_limit_per_day
    end

    # Claims one embedding for today. False (and nothing is counted) once the limit is reached.
    def spend!
      # execute, not select_values: a request's query cache would answer a repeat of the same SQL.
      rows = connection.execute(sanitize_sql_array([
        "INSERT INTO embedding_usages (day, count, created_at, updated_at) " \
        "SELECT #{TODAY}, 1, now(), now() WHERE ? > 0 " \
        "ON CONFLICT (day) DO UPDATE SET count = embedding_usages.count + 1, updated_at = now() " \
        "WHERE embedding_usages.count < ? RETURNING count", limit, limit
      ])).values
      rows.any?
    end

    # Gives a claimed embedding back (the call to the embedding service failed).
    def refund!
      where("day = #{TODAY} AND count > 0").update_all("count = count - 1")
    end

    def used_today
      where("day = #{TODAY}").pick(:count) || 0
    end
  end
end

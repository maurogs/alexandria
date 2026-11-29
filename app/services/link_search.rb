# Ranks matching links by relevance instead of simply returning the newest
# matches. Used by the AI librarian to choose the sources it answers with.
class LinkSearch
  def self.call(user, query, limit: 8)
    links = user.links.search(query).active.includes(:tags).limit(250).to_a
    return [] if links.empty?

    terms = SearchTerms.call(query)
    links.sort_by { |link| [ -score(link, terms), -link.created_at.to_i ] }.first(limit)
  end

  def self.score(link, terms)
    title = SearchTerms.normalize(link.title)
    summary = SearchTerms.normalize(link.summary)
    description = SearchTerms.normalize(link.description)
    content = SearchTerms.normalize(link.content.to_s[0, 4000])
    tags = link.tags.map { |tag| SearchTerms.normalize(tag.name) }.join(" ")
    category = SearchTerms.normalize(link.category)
    domain = SearchTerms.normalize(link.domain)

    terms.sum do |term|
      score = 0
      score += 10 if title.include?(term)
      score += 6 if tags.include?(term)
      score += 4 if summary.include?(term)
      score += 3 if description.include?(term)
      score += 2 if category.include?(term)
      score += 1 if content.include?(term)
      score += 1 if domain.include?(term)
      score
    end
  end
end

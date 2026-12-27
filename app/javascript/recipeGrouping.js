import { formatSourceLabel } from './components/SourcePreview'

export const GROUP_OPTIONS = [
  { key: 'alphabetical', label: 'Alphabetical' },
  { key: 'author', label: 'Author' },
  { key: 'collections', label: 'Collection' },
  { key: 'created_at', label: 'Date added' },
  { key: 'favorite', label: 'Favorites' },
  { key: 'last_cooked_at', label: 'Last cooked' },
  { key: 'source', label: 'Source' }
]

export const GROUP_KEYS = GROUP_OPTIONS.map(option => option.key)

const stripDiacritics = str =>
  str.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase()

const toTimestamp = isoDate => {
  const time = isoDate ? new Date(isoDate).getTime() : NaN
  return Number.isNaN(time) ? null : time
}

const formatMonthYear = time =>
  time === null
    ? null
    : new Date(time).toLocaleDateString('en-US', { month: 'long', year: 'numeric' })

const compareFallbackLast = (fallback, compare) => (a, b) =>
  a === fallback ? 1 : b === fallback ? -1 : compare(a, b)

const compareBase = (a, b) => a.localeCompare(b, undefined, { sensitivity: 'base' })

const pickPreferredLabel = counts =>
  Object.entries(counts).sort(([aLabel, aCount], [bLabel, bCount]) => {
    if (bCount !== aCount) return bCount - aCount
    const aAccented = aLabel !== stripDiacritics(aLabel)
    const bAccented = bLabel !== stripDiacritics(bLabel)
    if (aAccented !== bAccented) return bAccented ? 1 : -1
    return aLabel.localeCompare(bLabel)
  })[0][0]

const groupByAlphabetical = recipes => {
  const groups = {}
  recipes.forEach(recipe => {
    const first = String(recipe.title || '').trim().charAt(0).toUpperCase()
    const key = /^[A-Z]$/.test(first) ? first : '#'
    ;(groups[key] ||= []).push(recipe)
  })
  return Object.keys(groups)
    .sort(compareFallbackLast('#', (a, b) => a.localeCompare(b)))
    .map(label => ({ label, items: groups[label] }))
}

const groupByMonth = (field, fallback) => recipes => {
  const groups = {}
  const maxTime = {}

  recipes.forEach(recipe => {
    const time = toTimestamp(recipe[field])
    const label = formatMonthYear(time) || fallback
    ;(groups[label] ||= []).push(recipe)
    maxTime[label] = Math.max(maxTime[label] ?? -Infinity, time ?? -Infinity)
  })

  return Object.keys(groups)
    .sort(compareFallbackLast(fallback, (a, b) => maxTime[b] - maxTime[a]))
    .map(label => ({
      label,
      collapsed: label === fallback,
      items:
        label === fallback
          ? [...groups[label]].sort((a, b) =>
              String(a.title || '').localeCompare(String(b.title || ''))
            )
          : [...groups[label]].sort((a, b) => {
              const diff =
                (toTimestamp(b[field]) ?? -Infinity) -
                (toTimestamp(a[field]) ?? -Infinity)
              return diff !== 0
                ? diff
                : String(a.title || '').localeCompare(String(b.title || ''))
            })
    }))
}

const groupByText = (getLabel, fallback) => recipes => {
  const groups = {}
  const counts = {}

  recipes.forEach(recipe => {
    const label = getLabel(recipe) || fallback
    const key = label === fallback ? label : stripDiacritics(label)
    ;(groups[key] ||= []).push(recipe)
    counts[key] ||= {}
    counts[key][label] = (counts[key][label] || 0) + 1
  })

  return Object.keys(groups)
    .map(key => ({
      label: key === fallback ? key : pickPreferredLabel(counts[key]),
      collapsed: key === fallback,
      items: groups[key]
    }))
    .sort((a, b) => compareFallbackLast(fallback, compareBase)(a.label, b.label))
}

const groupByFavorite = recipes => {
  const favorites = recipes.filter(r => r.favorite)
  const others = recipes.filter(r => !r.favorite)
  return [
    favorites.length > 0 && { label: 'Favorites', items: favorites },
    others.length > 0 && { label: 'Other recipes', items: others, collapsed: true }
  ].filter(Boolean)
}

const groupByCollections = (recipes, { collections = [] } = {}) => {
  const namesById = Object.fromEntries(collections.map(c => [String(c.id), c.name]))
  const groups = {}

  recipes.forEach(recipe => {
    const names = (recipe.collection_ids || [])
      .map(id => namesById[String(id)])
      .filter(Boolean)
    ;(names.length > 0 ? names : ['Uncollected']).forEach(label => {
      ;(groups[label] ||= []).push(recipe)
    })
  })

  return Object.keys(groups)
    .sort(compareFallbackLast('Uncollected', compareBase))
    .map(label => ({ label, collapsed: label === 'Uncollected', items: groups[label] }))
}

export const GROUPERS = {
  alphabetical: groupByAlphabetical,
  author: groupByText(r => String(r.author || '').trim() || null, 'No author'),
  collections: groupByCollections,
  created_at: groupByMonth('created_at', 'Unknown date'),
  favorite: groupByFavorite,
  last_cooked_at: groupByMonth('last_cooked_at', 'Never cooked'),
  source: groupByText(r => formatSourceLabel(r.source), 'No source')
}

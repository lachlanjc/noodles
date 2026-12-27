import React, { useState, useRef, useEffect } from 'react'
import PropTypes from 'prop-types'
import Fuse from 'fuse.js'

import BlankSlate from './BlankSlate'
import Button from './Button'
import Icon from './Icon'
import RecipeGridCard from './RecipeGridCard'
import RecipeListComplication from './RecipeListComplication'
import RecipeListItem from './RecipeListItem'
import SearchBar from './SearchBar'

const GROUP_BY_STORAGE_KEY = 'noodles:recipeListGroupBy'
const SEARCH_KEYS = ['title', 'description', 'source', 'author']

const GROUP_OPTIONS = [
  { key: 'alphabetical', label: 'Alphabetical' },
  { key: 'author', label: 'Author' },
  { key: 'collections', label: 'Collection' },
  { key: 'created_at', label: 'Date added' },
  { key: 'favorite', label: 'Favorites' },
  { key: 'last_cooked_at', label: 'Last cooked' },
  { key: 'source', label: 'Source' },
]

const loadGroupBy = () => {
  try {
    const saved = window.localStorage.getItem(GROUP_BY_STORAGE_KEY)
    if (saved === 'none') return null
    if (GROUP_OPTIONS.some(option => option.key === saved)) return saved
  } catch (_e) {
    // Ignore storage errors (e.g. private browsing)
  }
  return 'source'
}

const saveGroupBy = value => {
  try {
    window.localStorage.setItem(GROUP_BY_STORAGE_KEY, value || 'none')
  } catch (_e) {
    // Ignore storage errors
  }
}

const stripDiacritics = str =>
  str
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()

const formatSourceLabel = source => {
  const value = _.trim(source)
  if (!value) return 'No source'

  const urlMatch = value.match(/https?:\/\/[^\s)]+/i)
  if (urlMatch) {
    try {
      return new URL(urlMatch[0]).hostname.replace(/^www\./i, '')
    } catch (_e) {
      // Fall through to text cleanup
    }
  }

  return _.trim(value.replace(/\s*\([^)]*\)/g, '').split(',')[0]) || 'No source'
}

const getSourceDomain = label =>
  label && label !== 'No source' && !/\s/.test(label) && label.includes('.') ? label : null

const toTimestamp = isoDate => {
  const time = isoDate ? new Date(isoDate).getTime() : NaN
  return Number.isNaN(time) ? null : time
}

const formatMonthYear = timestamp =>
  timestamp === null
    ? null
    : new Date(timestamp).toLocaleDateString('en-US', { month: 'long', year: 'numeric' })

const compareFallbackLast = (fallback, compare) => (a, b) => {
  if (a === fallback) return 1
  if (b === fallback) return -1
  return compare(a, b)
}

const groupByAlphabetical = recipes => {
  const groups = _.groupBy(recipes, recipe => {
    const first = _.trim(recipe.title).charAt(0).toUpperCase()
    return /^[A-Z]$/.test(first) ? first : '#'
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
          ? _.sortBy(groups[label], 'title')
          : _.orderBy(
              groups[label],
              [r => toTimestamp(r[field]) ?? -Infinity, 'title'],
              ['desc', 'asc']
            )
    }))
}

const pickPreferredLabel = counts =>
  Object.entries(counts).sort(([aLabel, aCount], [bLabel, bCount]) => {
    if (bCount !== aCount) return bCount - aCount
    const aHasDiacritic = aLabel !== stripDiacritics(aLabel)
    const bHasDiacritic = bLabel !== stripDiacritics(bLabel)
    if (aHasDiacritic !== bHasDiacritic) return bHasDiacritic ? 1 : -1
    return aLabel.localeCompare(bLabel)
  })[0][0]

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
    .sort((a, b) =>
      compareFallbackLast(fallback, (x, y) =>
        x.localeCompare(y, undefined, { sensitivity: 'base' })
      )(a.label, b.label)
    )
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
  const namesById = {}
  collections.forEach(c => {
    namesById[String(c.id)] = c.name
  })

  const groups = {}
  recipes.forEach(recipe => {
    const names = (recipe.collection_ids || [])
      .map(id => namesById[String(id)])
      .filter(Boolean)
    const labels = names.length > 0 ? names : ['Uncollected']
    labels.forEach(label => {
      ;(groups[label] ||= []).push(recipe)
    })
  })

  return Object.keys(groups)
    .sort(
      compareFallbackLast('Uncollected', (a, b) =>
        a.localeCompare(b, undefined, { sensitivity: 'base' })
      )
    )
    .map(label => ({ label, collapsed: label === 'Uncollected', items: groups[label] }))
}

const formatAuthorLabel = recipe => _.trim(recipe.author) || null

const GROUPERS = {
  alphabetical: groupByAlphabetical,
  favorite: groupByFavorite,
  collections: groupByCollections,
  created_at: groupByMonth('created_at', 'Unknown date'),
  last_cooked_at: groupByMonth('last_cooked_at', 'Never cooked'),
  source: groupByText(r => formatSourceLabel(r.source), 'No source'),
  author: groupByText(formatAuthorLabel, 'No author')
}

const GroupByMenu = ({ value, onChange, options }) => {
  const [open, setOpen] = useState(false)
  const menuRef = useRef(null)

  useEffect(() => {
    if (!open) return
    const onOutsideClick = e => {
      if (menuRef.current && !menuRef.current.contains(e.target)) setOpen(false)
    }
    const onKeyDown = e => {
      if (e.key === 'Escape') setOpen(false)
    }
    document.addEventListener('click', onOutsideClick)
    document.addEventListener('keydown', onKeyDown)
    return () => {
      document.removeEventListener('click', onOutsideClick)
      document.removeEventListener('keydown', onKeyDown)
    }
  }, [open])

  return (
    <action
      ref={menuRef}
      type="button"
      className="dib mlm lh0 pointer grey-3 menu__toggle"
      aria-expanded={open}
      aria-label="Group by"
      tabIndex={0}
      onClick={e => {
        e.preventDefault()
        setOpen(prev => !prev)
      }}
    >
      <Icon glyph="controls" />
      <popmenu
        className="menu__content tl"
        style={{ right: 0, width: '11rem', display: open ? 'block' : 'none' }}
      >
        {options.map(({ key, label }) => {
          const active = value === key
          return (
            <a
              href={`#${key}`}
              key={key}
              className="menu__action fjb"
              style={{ height: 32 }}
              onClick={e => {
                e.preventDefault()
                e.stopPropagation()
                onChange(active ? null : key)
                setOpen(false)
              }}
            >
              <span>{label}</span>
              {active && <Icon glyph="checkmark" size={20} />}
            </a>
          )
        })}
      </popmenu>
    </action>
  )
}

const GroupHeading = ({ label, count, showFavicon, panelId, open, onToggle }) => {
  const domain = showFavicon ? getSourceDomain(label) : null
  return (
    <button
      type="button"
      aria-expanded={open}
      aria-controls={panelId}
      data-open={open ? '' : undefined}
      className="recipe-group__trigger border-top phm pvs bg-grey-5 grey-2 f5 b sans flex fac fjb w-100 pointer"
      onClick={onToggle}
    >
      <span className="flex fac">
        {domain && (
          <img
            src={`https://www.google.com/s2/favicons?domain=${encodeURIComponent(domain)}&size=32`}
            alt=""
            width={16}
            height={16}
            className="mrs"
            style={{ borderRadius: 2 }}
          />
        )}
        <span>{label}</span>
        {count > 1 && <span className="grey-3 normal f5 mls">{count}</span>}
      </span>
      <Icon glyph="down-caret" size={20} className="grey-3 recipe-group__caret" />
    </button>
  )
}

const RecipeList = ({
  recipesCore,
  collections = [],
  viewMode = 'list',
  onViewModeChange,
  createFromSearch,
  className,
  pub
}) => {
  const isGrid = viewMode === 'grid'
  const [search, setSearch] = useState('')
  const [groupBy, setGroupBy] = useState(() => (pub ? null : loadGroupBy()))
  const [collapsedGroups, setCollapsedGroups] = useState({})

  const handleGroupChange = next => {
    setGroupBy(next)
    setCollapsedGroups({})
    saveGroupBy(next)
  }

  const toggleGroup = (label, currentlyOpen) => {
    setCollapsedGroups(prev => ({ ...prev, [label]: currentlyOpen }))
  }

  let recipes = _.sortBy(recipesCore, 'title')
  const searching = !_.isEmpty(search)
  if (searching) {
    recipes = new Fuse(recipes, { threshold: 0.4, keys: SEARCH_KEYS }).search(search)
  }

  const menuOptions =
    collections.length > 0
      ? GROUP_OPTIONS
      : GROUP_OPTIONS.filter(option => option.key !== 'collections')
  const activeGroupBy =
    groupBy === 'collections' && collections.length === 0 ? null : groupBy
  const grouper = activeGroupBy && GROUPERS[activeGroupBy]
  const grouped = grouper ? grouper(recipes, { collections }) : null

  const renderItems = items =>
    items.map(recipe =>
      isGrid ? (
        <RecipeGridCard recipe={recipe} pub={pub} key={recipe.id} />
      ) : (
        <RecipeListItem recipe={recipe} pub={pub} key={recipe.id} />
      )
    )

  return (
    <div className={className}>
      <SearchBar
        onChange={e => setSearch(e.target.value)}
        count={_.size(recipesCore)}
        className={isGrid ? 'recipe-grid__search' : undefined}
        autoFocus
      >
        {onViewModeChange && (
          <RecipeListComplication
            is="button"
            type="button"
            onClick={() => onViewModeChange(isGrid ? 'list' : 'grid')}
            glyph={isGrid ? 'grid-rows' : 'grid'}
            tooltip={isGrid ? 'List view' : 'Grid view'}
            style={{ background: 'transparent', border: 0, padding: 0 }}
          />
        )}
        {!pub && (
          <GroupByMenu
            value={activeGroupBy}
            onChange={handleGroupChange}
            options={menuOptions}
          />
        )}
      </SearchBar>
      {grouped ? (
        <ul className="recipe-list list-reset mx-auto mbn">
          {grouped.map(({ label, items, collapsed }, idx) => {
            const defaultOpen = !collapsed || grouped.length === 1
            const open =
              label in collapsedGroups ? !collapsedGroups[label] : defaultOpen
            const panelId = `recipe-group-panel-${idx}`
            return (
              <li
                key={label}
                className={N.cxs(['recipe-group', isGrid && 'recipe-group--grid'])}
              >
                <GroupHeading
                  label={label}
                  count={items.length}
                  showFavicon={activeGroupBy === 'source'}
                  panelId={panelId}
                  open={open}
                  onToggle={() => toggleGroup(label, open)}
                />
                <div
                  id={panelId}
                  role="region"
                  aria-hidden={!open}
                  data-open={open ? '' : undefined}
                  className="recipe-group__panel"
                >
                  <ul
                    className={N.cxs([
                      'recipe-group__list list-reset man',
                      isGrid ? 'recipe-grid' : 'pan'
                    ])}
                  >
                    {renderItems(items)}
                  </ul>
                </div>
              </li>
            )
          })}
          {searching && _.isEmpty(recipes) && (
            <BlankSlate>
              <h3 className="man">No search results 🔍</h3>
              <p className={createFromSearch ? 'mb2' : 'mbn'}>
                Try searching for something less specific.
              </p>
              {createFromSearch && (
                <Button
                  color="blue"
                  href={`/recipes/new?${$.param({ title: search })}`}
                  children="New recipe with this title"
                />
              )}
            </BlankSlate>
          )}
        </ul>
      ) : (
        <ul
          className={N.cxs([
            'list-reset mx-auto mbn',
            isGrid ? 'recipe-grid' : 'recipe-list'
          ])}
        >
          {renderItems(recipes)}
          {searching && _.isEmpty(recipes) && (
            <BlankSlate>
              <h3 className="man">No search results 🔍</h3>
              <p className={createFromSearch ? 'mb2' : 'mbn'}>
                Try searching for something less specific.
              </p>
              {createFromSearch && (
                <Button
                  color="blue"
                  href={`/recipes/new?${$.param({ title: search })}`}
                  children="New recipe with this title"
                />
              )}
            </BlankSlate>
          )}
        </ul>
      )}
    </div>
  )
}

RecipeList.propTypes = {
  recipesCore: PropTypes.array.isRequired,
  collections: PropTypes.array,
  viewMode: PropTypes.oneOf(['list', 'grid']),
  onViewModeChange: PropTypes.func,
  pub: PropTypes.bool,
  createFromSearch: PropTypes.bool,
  className: PropTypes.string
}

RecipeList.defaultProps = {
  recipesCore: [],
  collections: [],
  viewMode: 'list',
  createFromSearch: false,
  pub: false
}

export default RecipeList

import React, { useState, useRef, useEffect, useLayoutEffect } from 'react'
import PropTypes from 'prop-types'
import Fuse from 'fuse.js'

import BlankSlate from './BlankSlate'
import Button from './Button'
import Icon from './Icon'
import RecipeGridCard, {
  applyCardViewTransition,
  getLastTransitionRecipeId,
  setLastTransitionRecipeId
} from './RecipeGridCard'
import RecipeListComplication from './RecipeListComplication'
import RecipeListItem from './RecipeListItem'
import SearchBar from './SearchBar'
import { formatSourceLabel, getSourceDomain, SourceFavicon } from './SourcePreview'

const GROUP_BY_STORAGE_KEY = 'noodles:recipeListGroupBy'
const SEARCH_KEYS = ['title', 'description', 'source', 'author']

const GROUP_OPTIONS = [
  { key: 'alphabetical', label: 'Alphabetical' },
  { key: 'author', label: 'Author' },
  { key: 'collections', label: 'Collection' },
  { key: 'created_at', label: 'Date added' },
  { key: 'favorite', label: 'Favorites' },
  { key: 'last_cooked_at', label: 'Last cooked' },
  { key: 'source', label: 'Source' }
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

const GROUPERS = {
  alphabetical: groupByAlphabetical,
  author: groupByText(r => _.trim(r.author) || null, 'No author'),
  collections: groupByCollections,
  created_at: groupByMonth('created_at', 'Unknown date'),
  favorite: groupByFavorite,
  last_cooked_at: groupByMonth('last_cooked_at', 'Never cooked'),
  source: groupByText(r => formatSourceLabel(r.source), 'No source')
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
        {domain && <SourceFavicon domain={domain} size={16} />}
        <span>{label}</span>
        {count > 1 && <span className="grey-3 normal f5 mls">{count}</span>}
      </span>
      <Icon glyph="down-caret" size={20} className="grey-3 recipe-group__caret" />
    </button>
  )
}

const SR_ONLY_STYLE = {
  position: 'absolute',
  width: 1,
  height: 1,
  padding: 0,
  margin: -1,
  overflow: 'hidden',
  clip: 'rect(0, 0, 0, 0)',
  whiteSpace: 'nowrap',
  border: 0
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

  useLayoutEffect(() => {
    if (!isGrid) return
    const lastId = getLastTransitionRecipeId()
    if (lastId) {
      applyCardViewTransition(
        document.querySelector(`.recipe-card[data-recipe-id="${lastId}"]`)
      )
    }

    const onCaptureClick = e => {
      const card = e.target.closest?.('.recipe-card')
      if (!card) return
      setLastTransitionRecipeId(card.dataset.recipeId)
      applyCardViewTransition(card)
    }
    document.addEventListener('click', onCaptureClick, true)
    return () => document.removeEventListener('click', onCaptureClick, true)
  }, [isGrid])

  const handleGroupChange = next => {
    setGroupBy(next)
    setCollapsedGroups({})
    saveGroupBy(next)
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

  const Item = isGrid ? RecipeGridCard : RecipeListItem
  const renderItems = items =>
    items.map(recipe => (
      <Item
        recipe={recipe}
        pub={pub}
        showSource={activeGroupBy !== 'source'}
        key={recipe.id}
      />
    ))

  const liveStatus = searching
    ? recipes.length === 0
      ? 'No search results'
      : `Showing ${recipes.length} ${recipes.length === 1 ? 'recipe' : 'recipes'}`
    : ''

  return (
    <div className={className}>
      <SearchBar
        onChange={e => setSearch(e.target.value)}
        count={_.size(recipesCore)}
        className={N.cxs(['recipe-list__search', isGrid && 'recipe-grid__search'])}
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
      <div role="status" aria-live="polite" style={SR_ONLY_STYLE}>
        {liveStatus}
      </div>
      {grouped ? (
        <ul className="recipe-list list-reset mx-auto mbn">
          {grouped.map(({ label, items, collapsed }, idx) => {
            const defaultOpen = !collapsed || grouped.length === 1
            const open = searching
              ? true
              : label in collapsedGroups
              ? !collapsedGroups[label]
              : defaultOpen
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
                  onToggle={() =>
                    setCollapsedGroups(prev => ({ ...prev, [label]: open }))
                  }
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
        </ul>
      ) : (
        <ul
          className={N.cxs([
            'list-reset mx-auto mbn',
            isGrid ? 'recipe-grid' : 'recipe-list'
          ])}
        >
          {renderItems(recipes)}
        </ul>
      )}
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

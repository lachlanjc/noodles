import React, { useState, useRef, useEffect } from 'react'
import PropTypes from 'prop-types'
import Fuse from 'fuse.js'

import BlankSlate from './BlankSlate'
import Button from './Button'
import Icon from './Icon'
import RecipeListComplication from './RecipeListComplication'
import RecipeListItem from './RecipeListItem'
import SearchBar from './SearchBar'

const GROUP_BY_STORAGE_KEY = 'noodles:recipeListGroupBy'

const GROUP_OPTIONS = [
  { key: 'alphabetical', label: 'Alphabetical' },
  { key: 'created_at', label: 'Date added' },
  { key: 'last_cooked_at', label: 'Last cooked' },
  { key: 'source', label: 'Source' }
]

const formatSourceLabel = source => {
  if (!source) return 'No source'
  let value = _.trim(source)
  if (!value) return 'No source'

  const urlMatch = value.match(/https?:\/\/[^\s)]+/i)
  if (urlMatch) {
    try {
      return new URL(urlMatch[0]).hostname.replace(/^www\./i, '')
    } catch (_e) {
      // Fall through to text cleanup
    }
  }

  value = value.replace(/\s*\([^)]*\)/g, '')
  value = value.split(',')[0]
  value = _.trim(value)
  return value || 'No source'
}

const normalizeSourceKey = label =>
  label
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()

const getSourceDomain = label => {
  if (!label || label === 'No source' || /\s/.test(label)) return null
  if (!label.includes('.')) return null
  return label
}

const formatMonthYear = isoDate => {
  if (!isoDate) return null
  const date = new Date(isoDate)
  if (Number.isNaN(date.getTime())) return null
  return date.toLocaleDateString('en-US', { month: 'long', year: 'numeric' })
}

const groupRecipes = (recipes, groupBy) => {
  if (groupBy === 'alphabetical') {
    const groups = _.groupBy(recipes, recipe => {
      const first = _.trim(recipe.title || '')
        .charAt(0)
        .toUpperCase()
      return /^[A-Z]$/.test(first) ? first : '#'
    })
    return Object.keys(groups)
      .sort((a, b) => {
        if (a === '#') return 1
        if (b === '#') return -1
        return a.localeCompare(b)
      })
      .map(label => ({ label, items: groups[label] }))
  }

  if (groupBy === 'created_at' || groupBy === 'last_cooked_at') {
    const fallback = groupBy === 'created_at' ? 'Unknown date' : 'Never cooked'
    const grouped = {}
    const sortKeys = {}

    recipes.forEach(recipe => {
      const raw = recipe[groupBy]
      const label = formatMonthYear(raw) || fallback
      if (!grouped[label]) {
        grouped[label] = []
        sortKeys[label] = raw ? new Date(raw).getTime() : -Infinity
      } else if (raw) {
        sortKeys[label] = Math.max(sortKeys[label], new Date(raw).getTime())
      }
      grouped[label].push(recipe)
    })

    return Object.keys(grouped)
      .sort((a, b) => {
        if (a === fallback) return 1
        if (b === fallback) return -1
        return sortKeys[b] - sortKeys[a]
      })
      .map(label => ({
        label,
        items:
          label === fallback
            ? _.sortBy(grouped[label], 'title')
            : _.orderBy(
                grouped[label],
                [
                  r =>
                    r[groupBy] ? new Date(r[groupBy]).getTime() : -Infinity,
                  'title'
                ],
                ['desc', 'asc']
              )
      }))
  }

  if (groupBy === 'source') {
    const groups = {}
    const labelCounts = {}

    recipes.forEach(recipe => {
      const label = formatSourceLabel(recipe.source)
      const key = label === 'No source' ? label : normalizeSourceKey(label)
      if (!groups[key]) {
        groups[key] = []
        labelCounts[key] = {}
      }
      groups[key].push(recipe)
      labelCounts[key][label] = (labelCounts[key][label] || 0) + 1
    })

    const pickLabel = key => {
      if (key === 'No source') return key
      const entries = Object.entries(labelCounts[key])
      entries.sort((a, b) => {
        if (b[1] !== a[1]) return b[1] - a[1]
        const aScore = a[0] !== normalizeSourceKey(a[0]) ? 1 : 0
        const bScore = b[0] !== normalizeSourceKey(b[0]) ? 1 : 0
        if (aScore !== bScore) return bScore - aScore
        return a[0].localeCompare(b[0])
      })
      return entries[0][0]
    }

    return Object.keys(groups)
      .map(key => ({ label: pickLabel(key), items: groups[key] }))
      .sort((a, b) => {
        if (a.label === 'No source') return 1
        if (b.label === 'No source') return -1
        return a.label.localeCompare(b.label, undefined, { sensitivity: 'base' })
      })
  }

  return null
}

const RecipeList = ({
  recipesCore,
  hideFilter,
  createFromSearch,
  className,
  pub,
  children
}) => {
  let recipes = _.sortBy(recipesCore, 'title')

  const [search, setSeach] = useState('')
  const handleInputChange = e => setSeach(e.target.value)

  const [groupBy, setGroupBy] = useState(() => {
    if (pub) return null
    try {
      const saved = window.localStorage.getItem(GROUP_BY_STORAGE_KEY)
      if (saved === 'none') return null
      if (GROUP_OPTIONS.some(option => option.key === saved)) return saved
    } catch (_e) {
      // Ignore storage errors (e.g. private browsing)
    }
    return 'source'
  })
  const [menuOpen, setMenuOpen] = useState(false)
  const menuRef = useRef(null)

  useEffect(() => {
    if (!menuOpen) return
    const handleOutsideClick = e => {
      if (menuRef.current && !menuRef.current.contains(e.target)) {
        setMenuOpen(false)
      }
    }
    const handleKeyDown = e => {
      if (e.key === 'Escape') setMenuOpen(false)
    }
    document.addEventListener('click', handleOutsideClick)
    document.addEventListener('keydown', handleKeyDown)
    return () => {
      document.removeEventListener('click', handleOutsideClick)
      document.removeEventListener('keydown', handleKeyDown)
    }
  }, [menuOpen])

  const [favorites, setFavorites] = useState(false)
  if (favorites) recipes = _.filter(recipes, 'favorite')

  const keys = ['title', 'description', 'source']
  const fuse = new Fuse(recipes, { threshold: 0.4, keys })
  const searching = !_.isEmpty(search)
  if (searching) recipes = fuse.search(search)

  const grouped = groupBy ? groupRecipes(recipes, groupBy) : null

  return (
    <div className={className}>
      <SearchBar
        onChange={handleInputChange}
        count={_.size(recipesCore)}
        autoFocus
      >
        {children}
        {!pub && (
          <action
            ref={menuRef}
            type="button"
            className="dib mlm lh0 pointer grey-3 menu__toggle"
            aria-expanded={menuOpen}
            aria-label="Group by"
            tabIndex={0}
            onClick={e => {
              e.preventDefault()
              setMenuOpen(open => !open)
            }}
          >
            <Icon glyph="controls" />
            <popmenu
              className="menu__content tl"
              style={{
                right: 0,
                width: '11rem',
                display: menuOpen ? 'block' : 'none'
              }}
            >
              {GROUP_OPTIONS.map(({ key, label }) => {
                const active = groupBy === key
                return (
                  <a
                    href={`#${key}`}
                    key={key}
                    className="menu__action fjb"
                    onClick={e => {
                      e.preventDefault()
                      e.stopPropagation()
                      const next = active ? null : key
                      setGroupBy(next)
                      try {
                        window.localStorage.setItem(GROUP_BY_STORAGE_KEY, next || 'none')
                      } catch (_e) {
                        // Ignore storage errors
                      }
                      setMenuOpen(false)
                    }}
                    style={{ height: 32 }}
                  >
                    <span>{label}</span>
                    {active && <Icon glyph="checkmark" size={20} />}
                  </a>
                )
              })}
            </popmenu>
          </action>
        )}
        {/* {!hideFilter && (
          <RecipeListComplication
            is="button"
            onClick={setFavorites}
            glyph={favorites ? 'like-fill' : 'like'}
            color={favorites ? 'pink' : 'grey-3' + ' invisible-input'}
            tooltip={favorites ? 'Show all recipes' : 'Only show favorites'}
          />
        )} */}
      </SearchBar>
      <ul className="list-reset mx-auto mbn">
        {grouped
          ? grouped.map(({ label, items }) => (
              <React.Fragment key={label}>
                <li className="border-top phm pvs bg-grey-5 grey-2 f5 b sans flex fac">
                  {groupBy === 'source' && getSourceDomain(label) && (
                    <img
                      src={`https://www.google.com/s2/favicons?domain=${encodeURIComponent(
                        getSourceDomain(label)
                      )}&size=32`}
                      alt=""
                      width={16}
                      height={16}
                      className="mrs"
                      style={{ borderRadius: 2 }}
                    />
                  )}
                  <span>{label}</span>
                </li>
                {_.map(items, recipe => (
                  <RecipeListItem recipe={recipe} pub={pub} key={recipe.id} />
                ))}
              </React.Fragment>
            ))
          : _.map(recipes, recipe => (
              <RecipeListItem recipe={recipe} pub={pub} key={recipe.id} />
            ))}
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
    </div>
  )
}

RecipeList.propTypes = {
  recipesCore: PropTypes.array.isRequired,
  pub: PropTypes.bool,
  createFromSearch: PropTypes.bool,
  className: PropTypes.string
}

RecipeList.defaultProps = {
  recipesCore: [],
  hideFilter: false,
  createFromSearch: false,
  pub: false
}

export default RecipeList

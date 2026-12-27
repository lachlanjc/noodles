import React, { useState, useRef, useEffect } from 'react'
import PropTypes from 'prop-types'
import Fuse from 'fuse.js'

import { useStoredState } from '../storage'
import { useViewTransitionCard } from '../useViewTransitionCard'
import { GROUP_OPTIONS, GROUP_KEYS, GROUPERS } from '../recipeGrouping'
import BlankSlate from './BlankSlate'
import Button from './Button'
import Icon from './Icon'
import RecipeGridCard, {
  LAST_RECIPE_KEY,
  applyCardViewTransition
} from './RecipeGridCard'
import RecipeListComplication from './RecipeListComplication'
import RecipeListItem from './RecipeListItem'
import SearchBar from './SearchBar'
import { getSourceDomain, SourceFavicon } from './SourcePreview'

const GROUP_BY_STORAGE_KEY = 'noodles:recipeListGroupBy'
const SEARCH_KEYS = ['title', 'description', 'source', 'author']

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

const RecipeList = ({
  recipesCore,
  collections = [],
  viewMode = 'grid',
  onViewModeChange,
  createFromSearch,
  className,
  pub
}) => {
  const isGrid = viewMode === 'grid'
  const [search, setSearch] = useState('')
  const [storedGroupBy, setStoredGroupBy] = useStoredState(
    GROUP_BY_STORAGE_KEY,
    'source',
    GROUP_KEYS
  )
  const groupBy = pub ? null : storedGroupBy
  const [collapsedGroups, setCollapsedGroups] = useState({})

  useViewTransitionCard({
    enabled: isGrid,
    storageKey: LAST_RECIPE_KEY,
    cardSelector: '.recipe-card',
    idAttr: 'data-recipe-id',
    apply: applyCardViewTransition
  })

  const handleGroupChange = next => {
    setStoredGroupBy(next)
    setCollapsedGroups({})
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
  viewMode: 'grid',
  createFromSearch: false,
  pub: false
}

export default RecipeList

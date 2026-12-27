import React, { useState } from 'react'
import PropTypes from 'prop-types'

import Document from './Document'
import RecipeList from './RecipeList'

const VIEW_STORAGE_KEY = 'noodles:recipeListView'

const loadViewMode = () => {
  try {
    const saved = window.localStorage.getItem(VIEW_STORAGE_KEY)
    if (saved === 'grid' || saved === 'list') return saved
  } catch (_e) {
    // Ignore storage errors (e.g. private browsing)
  }
  return 'list'
}

const saveViewMode = mode => {
  try {
    window.localStorage.setItem(VIEW_STORAGE_KEY, mode)
  } catch (_e) {
    // Ignore storage errors
  }
}

const RecipesHomeList = ({ recipes, collections = [] }) => {
  const [viewMode, setViewMode] = useState(loadViewMode)

  const handleViewModeChange = next => {
    setViewMode(next)
    saveViewMode(next)
  }

  return (
    <Document
      mw={7}
      className={viewMode === 'grid' ? 'recipe-list-container--grid pvn phm phn-ns' : 'pan'}
      style={{
        height: 'intrinsic',
        borderRadius: 10
      }}
    >
      <RecipeList
        recipesCore={recipes}
        collections={collections}
        viewMode={viewMode}
        onViewModeChange={handleViewModeChange}
        pub={false}
        createFromSearch
      />
    </Document>
  )
}

RecipesHomeList.propTypes = {
  recipes: PropTypes.array.isRequired,
  collections: PropTypes.array
}

export default RecipesHomeList

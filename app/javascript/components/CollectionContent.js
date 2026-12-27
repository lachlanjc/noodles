import React, { useState } from 'react'
import PropTypes from 'prop-types'

import RecipeList from './RecipeList'
import CollectionBlankSlate from './CollectionBlankSlate'

const VIEW_STORAGE_KEY = 'noodles:collectionView'

const loadViewMode = () => {
  try {
    const saved = window.localStorage.getItem(VIEW_STORAGE_KEY)
    if (saved === 'grid' || saved === 'list') return saved
  } catch (_e) {
    // Ignore storage errors (e.g. private browsing)
  }
  return 'grid'
}

const saveViewMode = mode => {
  try {
    window.localStorage.setItem(VIEW_STORAGE_KEY, mode)
  } catch (_e) {
    // Ignore storage errors
  }
}

const CollectionContent = ({ id, recipes, photo, pub }) => {
  const [viewMode, setViewMode] = useState(loadViewMode)

  const handleViewModeChange = next => {
    setViewMode(next)
    saveViewMode(next)
  }

  if (_.isEmpty(recipes)) {
    return <CollectionBlankSlate id={id} pub={pub} />
  }

  const hasPhoto = !_.isEmpty(photo)
  const className =
    viewMode === 'grid'
      ? hasPhoto
        ? 'document mw7 recipe-list-container--grid pvn phm phn-ns mbl'
        : 'recipe-list-container--grid pvn phm phn-ns'
      : hasPhoto
      ? 'document mw7 pan mbl'
      : undefined

  return (
    <RecipeList
      recipesCore={recipes}
      viewMode={viewMode}
      onViewModeChange={handleViewModeChange}
      pub={pub}
      hideFilter={pub}
      className={className}
    />
  )
}

CollectionContent.propTypes = {
  id: PropTypes.number.isRequired,
  recipes: PropTypes.array.isRequired,
  photo: PropTypes.string,
  pub: PropTypes.bool
}

export default CollectionContent

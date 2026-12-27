import React from 'react'
import PropTypes from 'prop-types'

import { useStoredState } from '../storage'
import RecipeList from './RecipeList'
import CollectionBlankSlate from './CollectionBlankSlate'
import { RECIPE_VIEW_KEY, RECIPE_VIEW_MODES } from './RecipesHomeList'

const CollectionContent = ({ id, recipes, photo, pub }) => {
  const [viewMode, setViewMode] = useStoredState(RECIPE_VIEW_KEY, 'grid', RECIPE_VIEW_MODES)

  if (_.isEmpty(recipes)) {
    return <CollectionBlankSlate id={id} pub={pub} />
  }

  const hasPhoto = !_.isEmpty(photo)
  const className =
    viewMode === 'grid'
      ? N.cxs([hasPhoto && 'document mw7 mbl', 'recipe-list-container--grid pvn phm phn-ns'])
      : hasPhoto
      ? 'document mw7 pan mbl'
      : undefined

  return (
    <RecipeList
      recipesCore={recipes}
      viewMode={viewMode}
      onViewModeChange={setViewMode}
      pub={pub}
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

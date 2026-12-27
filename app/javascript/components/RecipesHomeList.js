import React from 'react'
import PropTypes from 'prop-types'

import { useStoredState } from '../storage'
import Document from './Document'
import RecipeList from './RecipeList'

export const RECIPE_VIEW_KEY = 'noodles:recipeListView'
export const RECIPE_VIEW_MODES = ['grid', 'list']

const RecipesHomeList = ({ recipes, collections = [] }) => {
  const [viewMode, setViewMode] = useStoredState(RECIPE_VIEW_KEY, 'grid', RECIPE_VIEW_MODES)

  return (
    <Document
      mw={7}
      className={viewMode === 'grid' ? 'recipe-list-container--grid pvn phm phn-ns' : 'pan'}
      style={{ height: 'intrinsic', borderRadius: 10 }}
    >
      <RecipeList
        recipesCore={recipes}
        collections={collections}
        viewMode={viewMode}
        onViewModeChange={setViewMode}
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

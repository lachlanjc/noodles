import React from 'react'
import PropTypes from 'prop-types'

import Document from './Document'
import RecipeList from './RecipeList'
import RecipeListComplication from './RecipeListComplication'

const RecipesHomeList = ({ recipes, collections = [] }) => (
  <Document
    mw={7}
    className="pan"
    style={{
      height: 'intrinsic',
      borderRadius: 10
    }}
  >
    <RecipeList
      recipesCore={recipes}
      collections={collections}
      pub={false}
      createFromSearch
      searchCommands
    >
      <RecipeListComplication
        href={_.sample(_.map(recipes, _.property('path')))}
        glyph="rep"
        tooltip="Open a random recipe"
      />
    </RecipeList>
  </Document>
)

RecipesHomeList.propTypes = {
  recipes: PropTypes.array.isRequired,
  collections: PropTypes.array
}

export default RecipesHomeList

import React from 'react'

import RecipesHomeList from './RecipesHomeList'
import RecipesHomeSidebar from './RecipesHomeSidebar'
import SplitLayout from './SplitLayout'

const RecipesHome = ({ recipes = [], groceries = [], collections = [] }) => (
  <SplitLayout
    heading="Recipes"
    sidebar={
      <RecipesHomeSidebar groceries={groceries} collections={collections} />
    }
    content={<RecipesHomeList recipes={recipes} collections={collections} />}
  />
)

export default RecipesHome

import React from 'react'

import GroceriesCheckbox from './GroceriesCheckbox'

const GroceriesList = ({ items, showCompleted = false }) => (
  <ul
    className="groceries sans list-reset mtm mbn"
    children={items.map(item => (
      <GroceriesCheckbox
        name={item.name}
        id={item.id}
        completedAt={item.completed_at}
        showCompleted={showCompleted}
        key={`item-${item.id}`}
      />
    ))}
  />
)

export default GroceriesList

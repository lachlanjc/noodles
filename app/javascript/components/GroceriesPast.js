import React from 'react'
import PropTypes from 'prop-types'

import Document from './Document'
import SuperHeading from './SuperHeading'
import GroceriesList from './GroceriesList'

const formatDateKey = date =>
  `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(
    date.getDate()
  ).padStart(2, '0')}`

const groupByCompletedDate = groceries => {
  const grouped = Object.groupBy(
    groceries.filter(item => item.completed_at),
    item => formatDateKey(new Date(item.completed_at))
  )

  return Object.entries(grouped)
    .sort(([a], [b]) => b.localeCompare(a))
    .map(([key, items]) => {
      const [year, month, day] = key.split('-').map(Number)
      return {
        key,
        label: new Date(year, month - 1, day).toLocaleDateString(),
        items
      }
    })
}

const GroceriesPast = ({ groceries }) => {
  const groups = groupByCompletedDate(groceries)

  return (
    <Document mw={6}>
      <SuperHeading className="f2 f2-ns mvn-ns">Past grocery list items</SuperHeading>
      {groups.map(({ key, label, items }) => (
        <section className="groceries__group mtl" key={key}>
          <h2 className="f5 sans b caps grey-3 mtn mbn">{label}</h2>
          <GroceriesList items={items} />
        </section>
      ))}
    </Document>
  )
}

GroceriesPast.propTypes = {
  groceries: PropTypes.array.isRequired
}

export default GroceriesPast

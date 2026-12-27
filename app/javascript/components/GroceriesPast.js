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
  const groups = {}

  groceries.forEach(item => {
    if (!item.completed_at) return
    const date = new Date(item.completed_at)
    const key = formatDateKey(date)

    if (!groups[key]) {
      const dayStart = new Date(date.getFullYear(), date.getMonth(), date.getDate())
      groups[key] = {
        key,
        timestamp: dayStart.getTime(),
        label: dayStart.toLocaleDateString(),
        items: []
      }
    }

    groups[key].items.push(item)
  })

  return Object.values(groups).sort((a, b) => b.timestamp - a.timestamp)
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

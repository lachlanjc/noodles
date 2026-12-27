import React from 'react'
import PropTypes from 'prop-types'

import Document from './Document'
import SuperHeading from './SuperHeading'
import Button from './Button'
import Spacer from './Spacer'
import GroceriesBlankSlate from './GroceriesBlankSlate'
import GroceriesList from './GroceriesList'
import GroceriesForm from './GroceriesForm'
import ModalLink from './ModalLink'
import Icon from './Icon'

const mailto = items =>
  `mailto:?subject=Grocery%20list&body=${encodeURIComponent(
    _.join(_.map(items, 'name'), '\n') + '\n\nList from Noodles: https://getnoodl.es/'
  )}`

const Groceries = ({ groceries }) => (
  <div>
    <Document mw={6} className="mbn">
      <span
        className="dn db-p f5 sans grey-3"
        style={{ float: 'right', marginTop: 8 }}
      >
        {new Date().toLocaleDateString()}
      </span>
      <a
        href="/groceries/past"
        className="grey-3 dn-p"
        style={{ float: 'right', marginTop: 4 }}
        aria-label="View past items"
      >
        <Icon glyph="history" />
      </a>
      <SuperHeading className="f1-ns mvn-ns">Grocery list</SuperHeading>
      {_.isEmpty(groceries) ? (
        <GroceriesBlankSlate />
      ) : (
        [<GroceriesForm key="add" />, <GroceriesList items={groceries} key="list" />]
      )}
    </Document>
    <footer className="flex flex-cols flex-rows-ns fac-ns fjc-ns fjc phm mtm mbxl dn-p">
      <div className="flex-i fac">
        <Icon glyph="share" size={28} className="grey-3 mrs" />
        <Button color="grey-3" sm href={mailto(groceries)}>
          Email
        </Button>
        <Spacer x={16} />
        <Button color="grey-3" sm data-behavior="print">
          Print
        </Button>
      </div>
    </footer>
  </div>
)

Groceries.propTypes = {
  groceries: PropTypes.array.isRequired
}

export default Groceries

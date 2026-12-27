import React from 'react'

const CollectionHeader = ({ coll, pub }) => (
  <header
    className="w-100 bx flex fac db mbm image-header white bg-cover bg-center bg-no-repeat"
    style={{
      viewTransitionName: 'collection-photo',
      backgroundImage: `url('${coll.photo}')`
    }}
  >
    <main className="bx w-100 mw7 mx-auto tc phm">
      <h1
        className="coll__name c--inherit mvn f0 mega-ns lh"
        style={{ viewTransitionName: 'collection-title' }}
      >
        {coll.name}
      </h1>
      {coll.description && (
        <p className="c--inherit f3 mtm mx-auto mw6">{coll.description}</p>
      )}
      {pub && <p className="c--inherit o-80 mts">Published by {coll.publisher}</p>}
    </main>
  </header>
)

export default CollectionHeader

import React from 'react'

import CollectionHeader from './CollectionHeader'
import CollectionSidebar from './CollectionSidebar'
import CollectionContent from './CollectionContent'
import SplitLayout from './SplitLayout'

const CollectionPage = ({ collection, edit = false, pub = false }) => {
  const { id, shared_id, user_id, name, description, photo, recipes, created_at, updated_at } =
    collection
  const content = <CollectionContent id={id} recipes={recipes} photo={photo} pub={pub} />
  return (
    <main className={!photo && cx}>
      <CollectionHeader edit={edit} pub={pub} coll={collection} />
      {pub ? (
        content
      ) : (
        <SplitLayout
          sidebar={
            <CollectionSidebar
              id={collection.id}
              createdAt={created_at}
              updatedAt={updated_at}
            />
          }
          content={content}
          className="phn phl-ns"
        />
      )}
    </main>
  )
}

export default CollectionPage

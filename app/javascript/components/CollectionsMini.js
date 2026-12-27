import React from 'react'

import SidebarModule, {
  SidebarModuleHeading,
  SidebarModuleList,
  SidebarModuleListItem
} from './SidebarModule'

const CollectionsMini = ({ collections, ...props }) => (
  <SidebarModule {...props}>
    <SidebarModuleHeading>
      <a href="/collections" className="blue">
        Collections
      </a>
    </SidebarModuleHeading>
    <SidebarModuleList>
      {collections.map(coll => (
        <SidebarModuleListItem name={coll.name} path={coll.path} key={coll.path} />
      ))}
    </SidebarModuleList>
    {collections.length === 0 && (
      <p className="grey-3">
        No collections yet
        {' – '}
        <a href="/collections?new_collection=true" className="blue">
          create your first!
        </a>
      </p>
    )}
  </SidebarModule>
)

export default CollectionsMini

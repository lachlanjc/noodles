import React from 'react'

import SidebarModule, {
  SidebarModuleHeading,
  SidebarModuleList,
  SidebarModuleListItem
} from './SidebarModule'
import GroceriesForm from './GroceriesForm'

const GroceriesMini = ({ groceries, ...props }) => (
  <SidebarModule {...props}>
    <SidebarModuleHeading>
      <a href="/groceries" className="blue">
        Grocery list
      </a>
    </SidebarModuleHeading>
    {groceries.length > 0 && (
      <SidebarModuleList
        children={groceries.map((item, i) => (
          <SidebarModuleListItem name={item.name} key={item.name + i} />
        ))}
      />
    )}
    <GroceriesForm
      hideSubmit={groceries.length > 0}
      makeSuggestions={false}
      autoFocus={false}
      style={{}}
    />
  </SidebarModule>
)

export default GroceriesMini

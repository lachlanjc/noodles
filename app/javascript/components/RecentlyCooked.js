import React from 'react'
import PropTypes from 'prop-types'

import SidebarModule, {
  SidebarModuleHeading,
  SidebarModuleList,
  SidebarModuleListItem
} from './SidebarModule'

const findRecents = recipes =>
  _.slice(
    _.orderBy(
      _.filter(recipes, 'last_cooked_at'),
      r => new Date(r.last_cooked_at).getTime(),
      'desc'
    ),
    0,
    5
  )

const RecentlyCooked = ({ recipes, ...props }) => {
  const recents = findRecents(recipes)
  if (_.isEmpty(recents)) return null

  return (
    <SidebarModule {...props}>
      <SidebarModuleHeading>Recently cooked</SidebarModuleHeading>
      <SidebarModuleList>
        {_.map(recents, recipe => (
          <SidebarModuleListItem name={recipe.title} path={recipe.path} key={recipe.path} />
        ))}
      </SidebarModuleList>
    </SidebarModule>
  )
}

RecentlyCooked.propTypes = {
  recipes: PropTypes.array.isRequired
}

export default RecentlyCooked

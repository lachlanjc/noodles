import React from 'react'

const SidebarModule = ({ hidden = false, ...props }) => (
  <div className={hidden ? 'dn' : 'dn db-ns mtm'} {...props} />
)

export default SidebarModule

export const SidebarModuleHeading = props => (
  <h2 className="f3 grey-2 pvs border-bottom mtn mbs" {...props} />
)

export const SidebarModuleList = props => <ul className="list-reset mvn" {...props} />

export const SidebarModuleListItem = ({ name, path }) => (
  <li className="mts mbn">
    {!path ? (
      <span className="grey-2" children={name} />
    ) : (
      <a className="blue" href={path} children={name} />
    )}
  </li>
)

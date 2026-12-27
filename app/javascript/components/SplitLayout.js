import React from 'react'
import Spacer from './Spacer'
import SuperHeading from './SuperHeading'

const SplitLayout = ({
  heading,
  headingClassName,
  sidebar,
  content,
  contentClassName,
  className,
  ...props
}) => (
  <main
    {...props}
    style={{
      boxSizing: 'border-box',
      alignItems: 'flex-start',
      width: '100%'
    }}
    className={N.cxs(['flex-md', className || 'pvm phl-ns'])}
  >
    <aside className="w-50-m w-third-l measure--narrow-ns phm ptm pbs pan-ns man-ns">
      {heading && (
        <SuperHeading className={N.cxs(['mbm mbl-ns', headingClassName])} children={heading} />
      )}
      {sidebar}
    </aside>
    <Spacer x={48} className="dn dib-ns split-spacer" />
    {content}
  </main>
)

export default SplitLayout

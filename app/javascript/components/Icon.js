import React from 'react'
import Apps from 'supercons/Apps'
import CardText from 'supercons/CardText'
import Checkmark from 'supercons/Checkmark'
import CloudDownload from 'supercons/CloudDownload'
import Controls from 'supercons/Controls'
import Copy from 'supercons/Copy'
import Delete from 'supercons/Delete'
import DoorLeave from 'supercons/DoorLeave'
import DownCaret from 'supercons/DownCaret'
import Edit from 'supercons/Edit'
import Embed from 'supercons/Embed'
import Emoji from 'supercons/Emoji'
import Explore from 'supercons/Explore'
import Grid from 'supercons/Grid'
import GridRows from 'supercons/GridRows'
import History from 'supercons/History'
import Home from 'supercons/Home'
import Like from 'supercons/Like'
import LikeFill from 'supercons/LikeFill'
import Link from 'supercons/Link'
import List from 'supercons/List'
import Menu from 'supercons/Menu'
import More from 'supercons/More'
import Notification from 'supercons/Notification'
import Photo from 'supercons/Photo'
import PhotoFill from 'supercons/PhotoFill'
import Pin from 'supercons/Pin'
import Plus from 'supercons/Plus'
import Post from 'supercons/Post'
import Print from 'supercons/Print'
import PrivateOutline from 'supercons/PrivateOutline'
import Rep from 'supercons/Rep'
import Search from 'supercons/Search'
import Settings from 'supercons/Settings'
import Share from 'supercons/Share'
import Support from 'supercons/Support'
import ViewClose from 'supercons/ViewClose'
import ViewForward from 'supercons/ViewForward'

const GLYPHS = {
  apps: Apps,
  'card-text': CardText,
  checkmark: Checkmark,
  'cloud-download': CloudDownload,
  controls: Controls,
  copy: Copy,
  delete: Delete,
  'door-leave': DoorLeave,
  'down-caret': DownCaret,
  edit: Edit,
  embed: Embed,
  emoji: Emoji,
  explore: Explore,
  grid: Grid,
  'grid-rows': GridRows,
  history: History,
  home: Home,
  like: Like,
  'like-fill': LikeFill,
  link: Link,
  list: List,
  menu: Menu,
  more: More,
  notification: Notification,
  photo: Photo,
  'photo-fill': PhotoFill,
  pin: Pin,
  plus: Plus,
  post: Post,
  print: Print,
  'private-outline': PrivateOutline,
  rep: Rep,
  search: Search,
  settings: Settings,
  share: Share,
  support: Support,
  'view-close': ViewClose,
  'view-forward': ViewForward
}

const Icon = ({ glyph, 'aria-label': ariaLabel, ...props }) => {
  const Component = GLYPHS[glyph]
  if (!Component) {
    return null
  }
  return (
    <Component
      aria-hidden={ariaLabel ? undefined : true}
      aria-label={ariaLabel}
      {...props}
    />
  )
}

export default Icon

export const AllIcons = () => (
  <section
    style={{
      display: 'grid',
      gridTemplateColumns: 'repeat(auto-fill, minmax(48px, 1fr))',
      gridGap: 16
    }}
  >
    {Object.keys(GLYPHS).map(key => (
      <Icon glyph={key} size={48} key={key} />
    ))}
  </section>
)

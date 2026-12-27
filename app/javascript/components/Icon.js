import React from 'react'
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
import Web from 'supercons/Web'

const GLYPHS = {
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
  'view-forward': ViewForward,
  web: Web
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

export const CollectionsIcon = ({ size = 32, ...props }) => (
  <svg
    fillRule="evenodd"
    clipRule="evenodd"
    strokeLinejoin="round"
    strokeMiterlimit="1.414"
    xmlns="http://www.w3.org/2000/svg"
    aria-labelledby="title"
    viewBox="0 0 32 32"
    preserveAspectRatio="xMidYMid meet"
    fill="currentColor"
    width={size}
    height={size}
    {...props}
  >
    <path d="M12.862 12.776c.072-.302.138-.842.138-1.776s-.066-1.474-.138-1.776a2.012 2.012 0 0 0-.017-.069 2.103 2.103 0 0 0-.069-.017C12.474 9.066 11.934 9 11 9s-1.474.066-1.776.138a2.08 2.08 0 0 0-.069.017 2.08 2.08 0 0 0-.017.069C9.066 9.526 9 10.066 9 11s.066 1.474.138 1.776l.017.069.069.017c.302.072.842.138 1.776.138s1.474-.066 1.776-.138l.069-.017.017-.069zm10 0c.072-.302.138-.842.138-1.776s-.066-1.474-.138-1.776a2.012 2.012 0 0 0-.017-.069 2.103 2.103 0 0 0-.069-.017C22.474 9.066 21.934 9 21 9s-1.474.066-1.776.138a2.103 2.103 0 0 0-.069.017l-.017.069C19.066 9.526 19 10.066 19 11s.066 1.474.138 1.776l.017.069.069.017c.302.072.842.138 1.776.138s1.474-.066 1.776-.138l.069-.017.017-.069zm-10 10c.072-.302.138-.842.138-1.776s-.066-1.474-.138-1.776a2.034 2.034 0 0 0-.017-.069 2.034 2.034 0 0 0-.069-.017C12.474 19.066 11.934 19 11 19s-1.474.066-1.776.138a2.012 2.012 0 0 0-.069.017l-.017.069C9.066 19.526 9 20.066 9 21s.066 1.474.138 1.776l.017.069.069.017c.302.072.842.138 1.776.138s1.474-.066 1.776-.138l.069-.017.017-.069zm10 0c.072-.302.138-.842.138-1.776s-.066-1.474-.138-1.776a2.034 2.034 0 0 0-.017-.069 2.034 2.034 0 0 0-.069-.017C22.474 19.066 21.934 19 21 19s-1.474.066-1.776.138a2.034 2.034 0 0 0-.069.017l-.017.069c-.072.302-.138.842-.138 1.776s.066 1.474.138 1.776l.017.069.069.017c.302.072.842.138 1.776.138s1.474-.066 1.776-.138l.069-.017.017-.069zM15 11c0 2.007-.275 2.861-.707 3.293-.432.432-1.286.707-3.293.707s-2.861-.275-3.293-.707C7.275 13.861 7 13.007 7 11s.275-2.861.707-3.293C8.139 7.275 8.993 7 11 7s2.861.275 3.293.707C14.725 8.139 15 8.993 15 11zm10 0c0 2.007-.275 2.861-.707 3.293-.432.432-1.286.707-3.293.707s-2.861-.275-3.293-.707C17.275 13.861 17 13.007 17 11s.275-2.861.707-3.293C18.139 7.275 18.993 7 21 7s2.861.275 3.293.707C24.725 8.139 25 8.993 25 11zM14.293 24.293c.432-.432.707-1.286.707-3.293s-.275-2.861-.707-3.293C13.861 17.275 13.007 17 11 17s-2.861.275-3.293.707C7.275 18.139 7 18.993 7 21s.275 2.861.707 3.293C8.139 24.725 8.993 25 11 25s2.861-.275 3.293-.707zM25 21c0 2.007-.275 2.861-.707 3.293-.432.432-1.286.707-3.293.707s-2.861-.275-3.293-.707C17.275 23.861 17 23.007 17 21s.275-2.861.707-3.293C18.139 17.275 18.993 17 21 17s2.861.275 3.293.707c.432.432.707 1.286.707 3.293z" />
  </svg>
)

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

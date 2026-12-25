import { setupReactComponents } from './react_mount'

import Nav from './components/Nav'
import FlashContainer from './components/Flash'
import SuperHeading from './components/SuperHeading'
import Icon, { AllIcons } from './components/Icon'
import Composer from './components/Composer'
import CopyButton from './components/CopyButton'
import ShareButton from './components/ShareButton'
import ApiKeys from './components/ApiKeys'

import RecipesHome from './components/RecipesHome'
import RecipesHomeBlank from './components/RecipesHomeBlankSlate'
import CollectionsHome from './components/CollectionsHome'
import CollectionsHomeBlankSlate from './components/CollectionsHomeBlankSlate'
import CollectionPage from './components/Collection'
import Groceries from './components/Groceries'
import GroceriesNew from './components/GroceriesNew'
import GroceriesPast from './components/GroceriesPast'

setupReactComponents({
  Nav,
  FlashContainer,
  SuperHeading,
  Icon,
  AllIcons,
  Composer,
  CopyButton,
  ShareButton,
  ApiKeys,
  RecipesHome,
  RecipesHomeBlank,
  CollectionsHome,
  CollectionsHomeBlankSlate,
  CollectionPage,
  Groceries,
  GroceriesNew,
  GroceriesPast
})

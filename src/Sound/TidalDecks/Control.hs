module Sound.TidalDecks.Control
    ( ControlMessage (..)
    , Deck (..)
    , deckGroup
    , play
    , setControl
    , triggerControl
    , volume
    ) where

import Data.Text (Text)
import Data.Text qualified as Text

data Deck = Deck1 | Deck2 | Deck3 | Deck4
    deriving stock (Bounded, Enum, Eq, Ord, Show)

data ControlMessage
    = SetControl
        { controlGroup :: Text
        , controlKey :: Text
        , controlValue :: Float
        }
    | TriggerControl
        { controlGroup :: Text
        , controlKey :: Text
        }
    deriving stock (Eq, Show)

deckGroup :: Deck -> Text
deckGroup deck = "[Channel" <> Text.pack (show (fromEnum deck + 1)) <> "]"

setControl :: Text -> Text -> Float -> ControlMessage
setControl = SetControl

triggerControl :: Text -> Text -> ControlMessage
triggerControl = TriggerControl

play :: Deck -> Bool -> ControlMessage
play deck enabled =
    SetControl (deckGroup deck) "play" (if enabled then 1 else 0)

volume :: Deck -> Float -> ControlMessage
volume deck = SetControl (deckGroup deck) "volume"

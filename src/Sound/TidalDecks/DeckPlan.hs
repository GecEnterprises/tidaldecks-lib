module Sound.TidalDecks.DeckPlan
    ( DeckPlan
    , DeckRequest (..)
    , Transport (..)
    , TransportCommand
    , ValidatedDeckRequest (..)
    , (#)
    , d1
    , d2
    , jumpcue
    , pause
    , play
    , setsong
    , stop
    , validateDeckRequest
    , volume
    ) where

import Data.Char (isAsciiLower, isDigit)
import Data.Text (Text)
import Data.Text qualified as Text
import Sound.TidalDecks.Control (Deck (..))

data Transport = Stop | Pause | Play
    deriving stock (Bounded, Enum, Eq, Ord, Show)

data DeckPlan = DeckPlan
    { planLoadCode :: Maybe Text
    , planTransport :: Maybe Transport
    , planCue :: Maybe Int
    , planVolume :: Maybe Float
    }
    deriving stock (Eq, Show)

data DeckRequest = DeckRequest
    { requestDeck :: Deck
    , requestPlan :: DeckPlan
    }
    deriving stock (Eq, Show)

data ValidatedDeckRequest = ValidatedDeckRequest
    { validatedDeck :: Deck
    , validatedLoadCode :: Maybe Text
    , validatedTransport :: Maybe Transport
    , validatedCue :: Maybe Int
    , validatedVolume :: Maybe Float
    }
    deriving stock (Eq, Show)

emptyPlan :: DeckPlan
emptyPlan = DeckPlan Nothing Nothing Nothing Nothing

setsong :: Text -> DeckPlan -> DeckPlan
setsong code plan = plan{planLoadCode = Just code}

class TransportCommand command where
    transportCommand :: Transport -> command

instance TransportCommand DeckPlan where
    transportCommand command = emptyPlan{planTransport = Just command}

instance TransportCommand (DeckPlan -> DeckPlan) where
    transportCommand command plan = plan{planTransport = Just command}

play :: TransportCommand command => command
play = transportCommand Play

pause :: TransportCommand command => command
pause = transportCommand Pause

stop :: TransportCommand command => command
stop = transportCommand Stop

jumpcue :: Int -> DeckPlan
jumpcue cue = emptyPlan{planCue = Just cue}

volume :: Float -> DeckPlan
volume level = emptyPlan{planVolume = Just level}

infixr 1 #

(#) :: DeckPlan -> DeckPlan -> DeckPlan
left # right =
    DeckPlan
        { planLoadCode = planLoadCode right <|> planLoadCode left
        , planTransport = planTransport right <|> planTransport left
        , planCue = planCue right <|> planCue left
        , planVolume = planVolume right <|> planVolume left
        }
  where
    Nothing <|> fallback = fallback
    value <|> _ = value

d1 :: DeckPlan -> DeckRequest
d1 = DeckRequest Deck1

d2 :: DeckPlan -> DeckRequest
d2 = DeckRequest Deck2

validateDeckRequest :: DeckRequest -> Either Text ValidatedDeckRequest
validateDeckRequest DeckRequest{requestDeck = deck, requestPlan = plan} = do
    if allAbsent
        then Left "at least one deck operation is required"
        else pure ()
    code <- traverse validateCode (planLoadCode plan)
    level <- traverse validateVolume (planVolume plan)
    cue <- traverse validateCue (planCue plan)
    pure $ ValidatedDeckRequest deck code (planTransport plan) cue level
  where
    allAbsent =
        planLoadCode plan == Nothing
            && planTransport plan == Nothing
            && planCue plan == Nothing
            && planVolume plan == Nothing
    validCodeCharacter character = isAsciiLower character || isDigit character
    validateCode code
        | Text.length code == 6 && Text.all validCodeCharacter code = Right code
        | otherwise = Left "Load Code must be exactly six lowercase ASCII letters or digits"
    validateVolume level
        | level >= 0 && level <= 1 = Right level
        | otherwise = Left "volume must be between 0 and 1"
    validateCue cue
        | cue >= 1 = Right cue
        | otherwise = Left "jumpcue must be at least 1"

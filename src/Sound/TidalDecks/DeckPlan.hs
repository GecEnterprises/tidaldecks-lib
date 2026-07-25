module Sound.TidalDecks.DeckPlan
    ( DeckAction (..)
    , DeckPlan
    , DeckRequest (..)
    , ComposablePlan ((#))
    , CrossfadeAssignment (..)
    , DesiredKey (..)
    , DesiredValue (..)
    , Switch
    , SyncTarget (..)
    , Transport (..)
    , TransportCommand
    , ValidatedDeckRequest (..)
    , beatjump
    , beatjumpabs
    , beatsync
    , bpm
    , center
    , crossfade
    , d1
    , d2
    , jumpcue
    , high
    , highkill
    , loop
    , loopbeats
    , loopdouble
    , loopexit
    , loophalve
    , loopin
    , loopout
    , looprecall
    , leader
    , left
    , low
    , lowkill
    , off
    , on
    , pause
    , play
    , phasesync
    , mid
    , midkill
    , reloop
    , right
    , setsong
    , stop
    , speed
    , sync
    , temposync
    , validateDeckRequest
    , volume
    ) where

import Data.Char (isAsciiLower, isDigit)
import Data.Map.Strict (Map)
import Data.Map.Strict qualified as Map
import Data.Text (Text)
import Data.Text qualified as Text
import Sound.TidalDecks.Control (Deck (..))

data Transport = Stop | Pause | Play
    deriving stock (Bounded, Enum, Eq, Ord, Show)

data Switch = Off | On
    deriving stock (Bounded, Enum, Eq, Ord, Show)

on, off :: Switch
on = On
off = Off

data SyncTarget = FollowSwitch Switch | Lead
    deriving stock (Eq, Ord, Show)

data CrossfadeAssignment
    = CrossfadeLeft
    | CrossfadeCenter
    | CrossfadeRight
    deriving stock (Bounded, Enum, Eq, Ord, Show)

left, center, right :: CrossfadeAssignment
left = CrossfadeLeft
center = CrossfadeCenter
right = CrossfadeRight

class SyncTargetValue value where
    toSyncTarget :: value -> SyncTarget

instance SyncTargetValue Switch where
    toSyncTarget = FollowSwitch

data Leader = Leader

instance SyncTargetValue Leader where
    toSyncTarget _ = Lead

leader :: Leader
leader = Leader

data DesiredKey
    = LoadCodeKey
    | TransportKey
    | VolumeKey
    | LoopEnabledKey
    | LoopBeatsKey
    | TempoKey
    | SyncKey
    | CrossfadeAssignmentKey
    | LowEqKey
    | MidEqKey
    | HighEqKey
    | LowKillKey
    | MidKillKey
    | HighKillKey
    deriving stock (Eq, Ord, Show)

data DesiredValue
    = TextValue Text
    | TransportValue Transport
    | FloatValue Float
    | SwitchValue Switch
    | BpmValue Float
    | SpeedValue Float
    | SyncValue SyncTarget
    | CrossfadeAssignmentValue CrossfadeAssignment
    deriving stock (Eq, Show)

data DeckAction
    = JumpCue Int
    | BeatJump Float
    | BeatJumpAbsolute Int
    | BeatSync
    | PhaseSync
    | TempoSync
    | LoopIn
    | LoopOut
    | LoopExit
    | LoopRecall
    | Reloop
    | LoopHalve
    | LoopDouble
    deriving stock (Eq, Show)

data DeckPlan = DeckPlan
    { planDesired :: Map DesiredKey DesiredValue
    , planActions :: [DeckAction]
    }
    deriving stock (Eq, Show)

class ComposablePlan plan where
    infixr 1 #
    (#) :: plan -> plan -> plan

data DeckRequest = DeckRequest
    { requestDeck :: Deck
    , requestPlan :: DeckPlan
    }
    deriving stock (Eq, Show)

data ValidatedDeckRequest = ValidatedDeckRequest
    { validatedDeck :: Deck
    , validatedDesired :: [(DesiredKey, DesiredValue)]
    , validatedActions :: [DeckAction]
    }
    deriving stock (Eq, Show)

emptyPlan :: DeckPlan
emptyPlan = DeckPlan Map.empty []

desired :: DesiredKey -> DesiredValue -> DeckPlan
desired key value = emptyPlan{planDesired = Map.singleton key value}

setsong :: Text -> DeckPlan -> DeckPlan
setsong code plan = plan{planDesired = Map.insert LoadCodeKey (TextValue code) (planDesired plan)}

class TransportCommand command where
    transportCommand :: Transport -> command

instance TransportCommand DeckPlan where
    transportCommand command = desired TransportKey (TransportValue command)

instance TransportCommand (DeckPlan -> DeckPlan) where
    transportCommand command plan =
        plan{planDesired = Map.insert TransportKey (TransportValue command) (planDesired plan)}

play, pause, stop :: TransportCommand command => command
play = transportCommand Play
pause = transportCommand Pause
stop = transportCommand Stop

jumpcue :: Int -> DeckPlan
jumpcue cue = emptyPlan{planActions = [JumpCue cue]}

beatjump :: Float -> DeckPlan
beatjump beats = emptyPlan{planActions = [BeatJump beats]}

beatjumpabs :: Int -> DeckPlan
beatjumpabs beat = emptyPlan{planActions = [BeatJumpAbsolute beat]}

bpm :: Float -> DeckPlan
bpm = desired TempoKey . BpmValue

speed :: Float -> DeckPlan
speed = desired TempoKey . SpeedValue

sync :: SyncTargetValue value => value -> DeckPlan
sync = desired SyncKey . SyncValue . toSyncTarget

crossfade :: CrossfadeAssignment -> DeckPlan
crossfade = desired CrossfadeAssignmentKey . CrossfadeAssignmentValue

beatsync, phasesync, temposync :: DeckPlan
beatsync = action BeatSync
phasesync = action PhaseSync
temposync = action TempoSync

volume :: Float -> DeckPlan
volume = desired VolumeKey . FloatValue

low, mid, high :: Float -> DeckPlan
low = desired LowEqKey . FloatValue
mid = desired MidEqKey . FloatValue
high = desired HighEqKey . FloatValue

lowkill, midkill, highkill :: Switch -> DeckPlan
lowkill = desired LowKillKey . SwitchValue
midkill = desired MidKillKey . SwitchValue
highkill = desired HighKillKey . SwitchValue

loop :: Switch -> DeckPlan
loop = desired LoopEnabledKey . SwitchValue

loopbeats :: Float -> DeckPlan
loopbeats = desired LoopBeatsKey . FloatValue

loopin, loopout, loopexit, looprecall, reloop, loophalve, loopdouble :: DeckPlan
loopin = action LoopIn
loopout = action LoopOut
loopexit = action LoopExit
looprecall = action LoopRecall
reloop = action Reloop
loophalve = action LoopHalve
loopdouble = action LoopDouble

action :: DeckAction -> DeckPlan
action operation = emptyPlan{planActions = [operation]}

instance ComposablePlan DeckPlan where
    leftPlan # rightPlan =
        DeckPlan
            { planDesired = Map.union (planDesired rightPlan) (planDesired leftPlan)
            , planActions = planActions leftPlan <> planActions rightPlan
            }

d1, d2 :: DeckPlan -> DeckRequest
d1 = DeckRequest Deck1
d2 = DeckRequest Deck2

validateDeckRequest :: DeckRequest -> Either Text ValidatedDeckRequest
validateDeckRequest DeckRequest{requestDeck = deck, requestPlan = plan} = do
    if Map.null (planDesired plan) && null (planActions plan)
        then Left "at least one deck operation is required"
        else pure ()
    traverse_ validateDesired (Map.toAscList (planDesired plan))
    traverse_ validateAction (planActions plan)
    pure $ ValidatedDeckRequest deck (Map.toAscList (planDesired plan)) (planActions plan)
  where
    traverse_ check = foldr ((>>) . check) (Right ())
    validateDesired (LoadCodeKey, TextValue code)
        | Text.length code == 6 && Text.all validCodeCharacter code = Right ()
        | otherwise = Left "Load Code must be exactly six lowercase ASCII letters or digits"
    validateDesired (TransportKey, TransportValue _) = Right ()
    validateDesired (VolumeKey, FloatValue level)
        | level >= 0 && level <= 1 = Right ()
        | otherwise = Left "volume must be between 0 and 1"
    validateDesired (key, FloatValue level)
        | key `elem` [LowEqKey, MidEqKey, HighEqKey] && level >= 0 && level <= 1 = Right ()
        | key `elem` [LowEqKey, MidEqKey, HighEqKey] = Left "EQ values must be between 0 and 1"
    validateDesired (key, SwitchValue _)
        | key `elem` [LowKillKey, MidKillKey, HighKillKey] = Right ()
    validateDesired (LoopEnabledKey, SwitchValue _) = Right ()
    validateDesired (LoopBeatsKey, FloatValue beats)
        | beats > 0 && beats <= 512 = Right ()
        | otherwise = Left "loopbeats must be greater than 0 and at most 512"
    validateDesired (TempoKey, BpmValue value)
        | value >= 1 && value <= 200 = Right ()
        | otherwise = Left "bpm must be between 1 and 200"
    validateDesired (TempoKey, SpeedValue value)
        | value >= 0.01 && value <= 4 = Right ()
        | otherwise = Left "speed must be between 0.01 and 4"
    validateDesired (SyncKey, SyncValue _) = Right ()
    validateDesired (CrossfadeAssignmentKey, CrossfadeAssignmentValue _) = Right ()
    validateDesired _ = Left "invalid value type for desired deck state"
    validateAction (JumpCue cue)
        | cue >= 1 = Right ()
        | otherwise = Left "jumpcue must be at least 1"
    validateAction (BeatJump beats)
        | abs beats >= 1 / 32 && abs beats <= 512 = Right ()
        | otherwise = Left "beatjump must be between -512 and -1/32 or between 1/32 and 512"
    validateAction (BeatJumpAbsolute beat)
        | beat >= 1 = Right ()
        | otherwise = Left "beatjumpabs must target beat 1 or later"
    validateAction _ = Right ()
    validCodeCharacter character = isAsciiLower character || isDigit character

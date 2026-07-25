module Sound.TidalDecks.MixerPlan
    ( MixerDesiredKey (..)
    , MixerDesiredValue (..)
    , MixerPlan
    , MixerRequest (..)
    , ValidatedMixerRequest (..)
    , crossfader
    , mixer
    , validateMixerRequest
    ) where

import Data.Map.Strict (Map)
import Data.Map.Strict qualified as Map
import Data.Text (Text)
import Sound.TidalDecks.DeckPlan (ComposablePlan (..))

data MixerDesiredKey = CrossfaderKey
    deriving stock (Eq, Ord, Show)

data MixerDesiredValue = CrossfaderValue Float
    deriving stock (Eq, Show)

newtype MixerPlan = MixerPlan
    { planDesired :: Map MixerDesiredKey MixerDesiredValue
    }
    deriving stock (Eq, Show)

newtype MixerRequest = MixerRequest
    { requestMixerPlan :: MixerPlan
    }
    deriving stock (Eq, Show)

newtype ValidatedMixerRequest = ValidatedMixerRequest
    { validatedMixerDesired :: [(MixerDesiredKey, MixerDesiredValue)]
    }
    deriving stock (Eq, Show)

crossfader :: Float -> MixerPlan
crossfader value = MixerPlan (Map.singleton CrossfaderKey (CrossfaderValue value))

mixer :: MixerPlan -> MixerRequest
mixer = MixerRequest

instance ComposablePlan MixerPlan where
    MixerPlan leftPlan # MixerPlan rightPlan =
        MixerPlan (Map.union rightPlan leftPlan)

validateMixerRequest :: MixerRequest -> Either Text ValidatedMixerRequest
validateMixerRequest (MixerRequest (MixerPlan desired))
    | Map.null desired = Left "at least one mixer operation is required"
    | otherwise = do
        traverse_ validateDesired (Map.toAscList desired)
        pure $ ValidatedMixerRequest (Map.toAscList desired)
  where
    traverse_ check = foldr ((>>) . check) (Right ())
    validateDesired (CrossfaderKey, CrossfaderValue value)
        | value >= -1 && value <= 1 = Right ()
        | otherwise = Left "crossfader must be between -1 and 1"

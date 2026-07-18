module Sound.TidalDecks.Pattern
    ( Arc (..)
    , Event (..)
    , Pattern
    , atom
    , fast
    , queryArc
    , silence
    , slow
    , stack
    , steps
    ) where

import Data.Maybe (mapMaybe)

data Arc = Arc
    { arcStart :: Rational
    , arcStop :: Rational
    }
    deriving stock (Eq, Show)

data Event a = Event
    { eventArc :: Arc
    , eventValue :: a
    }
    deriving stock (Eq, Functor, Show)

newtype Pattern a = Pattern
    { queryArc :: Arc -> [Event a]
    }

instance Functor Pattern where
    fmap f (Pattern query) = Pattern (map (fmap f) . query)

atom :: a -> Pattern a
atom value = steps [Just value]

silence :: Pattern a
silence = Pattern (const [])

stack :: [Pattern a] -> Pattern a
stack patterns = Pattern $ \arc -> concatMap (`queryArc` arc) patterns

fast :: Rational -> Pattern a -> Pattern a
fast factor _ | factor <= 0 = silence
fast factor pattern' = Pattern $ \(Arc start stop) ->
    map scaleEvent $ queryArc pattern' (Arc (start * factor) (stop * factor))
  where
    scaleEvent event =
        event
            { eventArc =
                Arc
                    (arcStart (eventArc event) / factor)
                    (arcStop (eventArc event) / factor)
            }

slow :: Rational -> Pattern a -> Pattern a
slow factor _ | factor <= 0 = silence
slow factor pattern' = fast (1 / factor) pattern'

steps :: [Maybe a] -> Pattern a
steps [] = silence
steps values = Pattern $ \query ->
    concatMap (eventsInCycle query) (cycleNumbers query)
  where
    count = fromIntegral (length values)
    cycleNumbers :: Arc -> [Integer]
    cycleNumbers query =
        [floor (arcStart query) .. ceiling (arcStop query) - 1]

    eventsInCycle query cycleNumber =
        mapMaybe
            (eventAt query (fromIntegral cycleNumber))
            (zip [0 :: Integer ..] values)

    eventAt _ _ (_, Nothing) = Nothing
    eventAt query cycleStart (index, Just value) =
        let whole =
                Arc
                    (cycleStart + fromIntegral index / count)
                    (cycleStart + fromIntegral (index + 1) / count)
         in Event <$> intersectArc query whole <*> pure value

intersectArc :: Arc -> Arc -> Maybe Arc
intersectArc (Arc leftStart leftStop) (Arc rightStart rightStop)
    | start < stop = Just (Arc start stop)
    | otherwise = Nothing
  where
    start = max leftStart rightStart
    stop = min leftStop rightStop

module Main (main) where

import Sound.TidalDecks
import Data.Text qualified as Text
import System.Environment (getArgs)
import Text.Read (readMaybe)

main :: IO ()
main = do
    arguments <- getArgs
    case arguments of
        [deckText, loadCode, transportText, cueText, volumeText]
            | Just deck <- parseDeck deckText
            , Just transport <- parseTransport transportText
            , Just cue <- readMaybe cueText
            , Just level <- readMaybe volumeText -> do
                let plan = setsong (Text.pack loadCode) $ transport $ jumpcue cue # volume level
                    request = deck plan
                sendDeckRequest defaultEndpoint request
                putStrLn ("deck request sent for " <> loadCode)
        _ -> putStrLn "Usage: tidal-decks DECK_NUMBER LOAD_CODE (play|pause|stop) CUE VOLUME"

parseDeck :: String -> Maybe (DeckPlan -> DeckRequest)
parseDeck value = do
    number <- readMaybe value
    case number :: Int of
        1 -> Just d1
        2 -> Just d2
        _ -> Nothing

parseTransport :: String -> Maybe (DeckPlan -> DeckPlan)
parseTransport "play" = Just play
parseTransport "pause" = Just pause
parseTransport "stop" = Just stop
parseTransport _ = Nothing

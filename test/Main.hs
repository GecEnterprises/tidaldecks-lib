module Main (main) where

import Control.Exception (IOException, try)
import Control.Monad (unless)
import Data.ByteString qualified as ByteString
import Data.List (isInfixOf)
import Sound.TidalDecks
import Sound.TidalDecks.Control qualified as Control

main :: IO ()
main = do
    testSteps
    testFast
    testOscEncoding
    testDeckExpression
    testInvalidLoadCode
    testTransportCommands
    testPartialDeckExpressions
    testCompositionAndLoops
    testTempoAndSync
    testEq
    testMixerAndCrossfade
    testInvalidSendRaisesError
    putStrLn "All TidalDecks tests passed"

testSteps :: IO ()
testSteps = do
    let events = queryArc (steps [Just 'x', Nothing, Just 'y', Nothing]) (Arc 0 1)
    assertEqual "step values" ['x', 'y'] (map eventValue events)
    assertEqual "step arcs" [Arc 0 (1 / 4), Arc (1 / 2) (3 / 4)] (map eventArc events)

testFast :: IO ()
testFast = do
    let events = queryArc (fast 2 (atom 'x')) (Arc 0 1)
    assertEqual "fast repeats" [Arc 0 (1 / 2), Arc (1 / 2) 1] (map eventArc events)

testOscEncoding :: IO ()
testOscEncoding = do
    let packet = encodeControlMessage (Control.play Deck1 True)
    assertEqual "OSC packet alignment" 0 (ByteString.length packet `mod` 4)
    assertEqual "OSC address prefix"
        (ByteString.pack [47, 109, 105, 120, 120, 120])
        (ByteString.take 6 packet)

testDeckExpression :: IO ()
testDeckExpression = do
    let request = d1 $ setsong "funstu" $ play $ jumpcue 2 # volume 0.5
    case encodeDeckRequest request of
        Left problem -> error (show problem)
        Right packet -> do
            assertEqual "deck request alignment" 0 (ByteString.length packet `mod` 4)
            assertEqual "deck request includes Load Code"
                True
                (ByteString.pack [102, 117, 110, 115, 116, 117] `ByteString.isInfixOf` packet)

testInvalidLoadCode :: IO ()
testInvalidLoadCode =
    case encodeDeckRequest (d1 $ setsong "Fun Stuff" $ play $ jumpcue 2 # volume 0.5) of
        Left _ -> pure ()
        Right _ -> error "invalid Load Code was accepted"

testTransportCommands :: IO ()
testTransportCommands = do
    assertTransport "play" play Play
    assertTransport "pause" pause Pause
    assertTransport "stop" stop Stop
  where
    assertTransport label command expected =
        case validateDeckRequest
            (d1 $ setsong "funstu" $ command $ jumpcue 2 # volume 0.5) of
            Left problem -> error (show problem)
            Right valid ->
                assertEqual (label <> " transport")
                    (Just (TransportValue expected))
                    (lookup TransportKey (validatedDesired valid))

testPartialDeckExpressions :: IO ()
testPartialDeckExpressions = do
    assertEncodes "jumpcue only" (d1 $ jumpcue 2)
    assertTransportPlan "play only" Play (d1 $ play)
    assertTransportPlan "pause only" Pause (d1 $ pause)
    assertTransportPlan "stop only" Stop (d2 $ stop)
    assertEncodes "volume only" (d2 $ volume 0.25)
  where
    assertEncodes label request =
        case encodeDeckRequest request of
            Left problem -> error (label <> " was rejected: " <> show problem)
            Right packet ->
                assertEqual (label <> " packet alignment")
                    0
                    (ByteString.length packet `mod` 4)
    assertTransportPlan label expected request =
        case validateDeckRequest request of
            Left problem -> error (label <> " was rejected: " <> show problem)
            Right valid ->
                assertEqual (label <> " transport")
                    (Just (TransportValue expected))
                    (lookup TransportKey (validatedDesired valid))

testCompositionAndLoops :: IO ()
testCompositionAndLoops = do
    let request = d1 $
            volume 0.2
                # loopbeats 4
                # loop on
                # jumpcue 2
                # beatjump (-4)
                # beatjumpabs 32
                # loopin
                # loopout
                # loopexit
                # looprecall
                # reloop
                # loophalve
                # loopdouble
                # volume 0.8
    valid <- either (error . show) pure (validateDeckRequest request)
    assertEqual "right-biased volume"
        (Just (FloatValue 0.8))
        (lookup VolumeKey (validatedDesired valid))
    assertEqual "loop enabled"
        (Just (SwitchValue on))
        (lookup LoopEnabledKey (validatedDesired valid))
    assertEqual "ordered actions"
        [JumpCue 2, BeatJump (-4), BeatJumpAbsolute 32, LoopIn, LoopOut, LoopExit, LoopRecall, Reloop, LoopHalve, LoopDouble]
        (validatedActions valid)
    case encodeDeckRequest request of
        Left problem -> error (show problem)
        Right packet -> do
            assertEqual "V2 request address" True
                (packetContains "/mixxx/tidal-decks/v2/deck/apply" packet)
            assertEqual "loop operation encoded" True
                (packetContains "loop.beats" packet)
            assertEqual "beatjump operation encoded" True
                (packetContains "beatjump" packet)
            assertEqual "absolute beatjump operation encoded" True
                (packetContains "beatjump.absolute" packet)
    case validateDeckRequest (d1 $ beatjump 0) of
        Left _ -> pure ()
        Right _ -> error "zero beatjump was accepted"
    case validateDeckRequest (d1 $ beatjumpabs 0) of
        Left _ -> pure ()
        Right _ -> error "beatjumpabs accepted beat zero"
  where
    packetContains text packet =
        ByteString.pack (map (fromIntegral . fromEnum) text)
            `ByteString.isInfixOf` packet

testTempoAndSync :: IO ()
testTempoAndSync = do
    let request = d1 $
            bpm 128
                # speed 1.05
                # sync on
                # sync leader
                # beatsync
                # phasesync
                # temposync
    valid <- either (error . show) pure (validateDeckRequest request)
    assertEqual "right-biased tempo"
        (Just (SpeedValue 1.05))
        (lookup TempoKey (validatedDesired valid))
    assertEqual "right-biased sync role"
        (Just (SyncValue Lead))
        (lookup SyncKey (validatedDesired valid))
    assertEqual "ordered sync actions"
        [BeatSync, PhaseSync, TempoSync]
        (validatedActions valid)
    case encodeDeckRequest request of
        Left problem -> error (show problem)
        Right packet -> do
            assertEqual "speed operation encoded" True
                (packetContains "tempo.speed" packet)
            assertEqual "sync action encoded" True
                (packetContains "sync.phase" packet)
  where
    packetContains text packet =
        ByteString.pack (map (fromIntegral . fromEnum) text)
            `ByteString.isInfixOf` packet

testEq :: IO ()
testEq = do
    let request = d1 $
            low 0.2
                # mid 0.5
                # high 0.8
                # lowkill on
                # midkill off
                # highkill on
                # low 0.3
    valid <- either (error . show) pure (validateDeckRequest request)
    assertEqual "right-biased low EQ"
        (Just (FloatValue 0.3))
        (lookup LowEqKey (validatedDesired valid))
    assertEqual "high kill"
        (Just (SwitchValue on))
        (lookup HighKillKey (validatedDesired valid))
    case encodeDeckRequest request of
        Left problem -> error (show problem)
        Right packet ->
            assertEqual "EQ operation encoded" True
                (packetContains "eq.low.kill" packet)
    case validateDeckRequest (d1 $ high 1.1) of
        Left _ -> pure ()
        Right _ -> error "out-of-range EQ was accepted"
  where
    packetContains text packet =
        ByteString.pack (map (fromIntegral . fromEnum) text)
            `ByteString.isInfixOf` packet

testMixerAndCrossfade :: IO ()
testMixerAndCrossfade = do
    let deckRequest = d1 $
            volume 0.8
                # crossfade left
                # crossfade right
    validDeck <- either (error . show) pure (validateDeckRequest deckRequest)
    assertEqual "right-biased crossfade assignment"
        (Just (CrossfadeAssignmentValue CrossfadeRight))
        (lookup CrossfadeAssignmentKey (validatedDesired validDeck))
    assertEqual "deck volume remains present"
        (Just (FloatValue 0.8))
        (lookup VolumeKey (validatedDesired validDeck))
    case encodeDeckRequest deckRequest of
        Left problem -> error (show problem)
        Right packet ->
            assertEqual "crossfade assignment encoded" True
                (packetContains "crossfade.assignment" packet)

    let mixerRequest = mixer $
            crossfader (-1)
                # crossfader 0.25
    validMixer <- either (error . show) pure (validateMixerRequest mixerRequest)
    assertEqual "right-biased crossfader"
        (Just (CrossfaderValue 0.25))
        (lookup CrossfaderKey (validatedMixerDesired validMixer))
    case encodeMixerRequest mixerRequest of
        Left problem -> error (show problem)
        Right packet -> do
            assertEqual "generic control address encoded" True
                (packetContains "/mixxx/v1/control/set" packet)
            assertEqual "master group encoded" True
                (packetContains "[Master]" packet)
            assertEqual "crossfader control encoded" True
                (packetContains "crossfader" packet)
    case validateMixerRequest (mixer $ crossfader 1.1) of
        Left _ -> pure ()
        Right _ -> error "out-of-range crossfader was accepted"
  where
    packetContains text packet =
        ByteString.pack (map (fromIntegral . fromEnum) text)
            `ByteString.isInfixOf` packet

testInvalidSendRaisesError :: IO ()
testInvalidSendRaisesError = do
    result <- try (sendDeckRequest defaultEndpoint invalidRequest)
        :: IO (Either IOException ())
    case result of
        Left exception ->
            assertEqual "invalid send error marker"
                True
                ("TidalDecks: invalid request:" `isInfixOf` show exception)
        Right () -> error "invalid request was silently accepted"
  where
    invalidRequest = d1 $ setsong "not valid" $ pause

assertEqual :: (Eq a, Show a) => String -> a -> a -> IO ()
assertEqual label expected actual =
    unless (expected == actual) $ error $ label <> ": expected " <> show expected <> ", got " <> show actual

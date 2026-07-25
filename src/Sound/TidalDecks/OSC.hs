module Sound.TidalDecks.OSC
    ( Endpoint (..)
    , defaultEndpoint
    , encodeControlMessage
    , encodeDeckRequest
    , encodeMixerRequest
    , sendControlMessage
    , sendDeckRequest
    , sendMixerRequest
    ) where

import Control.Exception (bracket)
import Data.Binary.Put (Put, putByteString, putFloatbe, putInt32be, runPut)
import Data.ByteString (ByteString)
import Data.ByteString qualified as ByteString
import Data.ByteString.Lazy qualified as LazyByteString
import Data.Int (Int32)
import Data.IORef (IORef, atomicModifyIORef', newIORef)
import Data.Text (Text)
import Data.Text qualified as TextValue
import Data.Text.Encoding qualified as Text
import Network.Socket
    ( AddrInfo (..)
    , HostName
    , ServiceName
    , SocketType (Datagram)
    , close
    , defaultHints
    , getAddrInfo
    , socket
    )
import Network.Socket.ByteString qualified as Socket
import System.IO.Unsafe (unsafePerformIO)
import Sound.TidalDecks.Control (ControlMessage (..))
import Sound.TidalDecks.DeckPlan
    ( DeckAction (..)
    , DeckRequest
    , DesiredKey (..)
    , DesiredValue (..)
    , SyncTarget (..)
    , Transport (..)
    , ValidatedDeckRequest (..)
    , validateDeckRequest
    )
import Sound.TidalDecks.MixerPlan
    ( MixerDesiredKey (..)
    , MixerDesiredValue (..)
    , MixerRequest
    , ValidatedMixerRequest (..)
    , validateMixerRequest
    )

data Endpoint = Endpoint
    { endpointHost :: HostName
    , endpointPort :: ServiceName
    }
    deriving stock (Eq, Show)

defaultEndpoint :: Endpoint
defaultEndpoint = Endpoint "127.0.0.1" "7000"

encodeControlMessage :: ControlMessage -> ByteString
encodeControlMessage message = LazyByteString.toStrict $ runPut $ case message of
    SetControl group key value -> do
        putOscString "/mixxx/v1/control/set"
        putOscString ",ssf"
        putOscString group
        putOscString key
        putFloatbe value
    TriggerControl group key -> do
        putOscString "/mixxx/v1/control/trigger"
        putOscString ",ss"
        putOscString group
        putOscString key

sendControlMessage :: Endpoint -> ControlMessage -> IO ()
sendControlMessage endpoint = sendPacket endpoint . encodeControlMessage

encodeDeckRequest :: DeckRequest -> Either Text ByteString
encodeDeckRequest = encodeDeckRequestWithId 0

encodeDeckRequestWithId :: Int32 -> DeckRequest -> Either Text ByteString
encodeDeckRequestWithId requestId request = do
    valid <- validateDeckRequest request
    let deckNumber = fromIntegral (fromEnum (validatedDeck valid) + 1)
        operations =
            map desiredOperation (validatedDesired valid)
                <> map actionOperation (validatedActions valid)
    pure $ LazyByteString.toStrict $ runPut $ do
        putOscString "/mixxx/tidal-decks/v2/deck/apply"
        putOscString (",ii" <> foldMap operationTags operations)
        putInt32be requestId
        putInt32be deckNumber
        mapM_ putOperation operations

encodeMixerRequest :: MixerRequest -> Either Text ByteString
encodeMixerRequest request = do
    valid <- validateMixerRequest request
    case validatedMixerDesired valid of
        [(CrossfaderKey, CrossfaderValue value)] ->
            pure $ encodeControlMessage $
                SetControl "[Master]" "crossfader" value
        _ -> Left "mixer plan contains unsupported operations"

data OperationValue = StringOperation Text | FloatOperation Float | IntOperation Int32

operationTags :: (Text, OperationValue) -> Text
operationTags (_, value) = "s" <> case value of
    StringOperation _ -> "s"
    FloatOperation _ -> "f"
    IntOperation _ -> "i"

putOperation :: (Text, OperationValue) -> Put
putOperation (name, value) = putOscString name >> case value of
    StringOperation text -> putOscString text
    FloatOperation number -> putFloatbe number
    IntOperation number -> putInt32be number

desiredOperation :: (DesiredKey, DesiredValue) -> (Text, OperationValue)
desiredOperation (LoadCodeKey, TextValue code) = ("load", StringOperation code)
desiredOperation (TransportKey, TransportValue value) = ("transport", IntOperation (transportValue value))
desiredOperation (VolumeKey, FloatValue value) = ("volume", FloatOperation value)
desiredOperation (LoopEnabledKey, SwitchValue value) = ("loop.enabled", IntOperation (fromIntegral (fromEnum value)))
desiredOperation (LoopBeatsKey, FloatValue value) = ("loop.beats", FloatOperation value)
desiredOperation (TempoKey, BpmValue value) = ("tempo.bpm", FloatOperation value)
desiredOperation (TempoKey, SpeedValue value) = ("tempo.speed", FloatOperation value)
desiredOperation (SyncKey, SyncValue (FollowSwitch value)) =
    ("sync.mode", IntOperation (fromIntegral (fromEnum value)))
desiredOperation (SyncKey, SyncValue Lead) = ("sync.mode", IntOperation 2)
desiredOperation (CrossfadeAssignmentKey, CrossfadeAssignmentValue value) =
    ("crossfade.assignment", IntOperation (fromIntegral (fromEnum value)))
desiredOperation (LowEqKey, FloatValue value) = ("eq.low", FloatOperation value)
desiredOperation (MidEqKey, FloatValue value) = ("eq.mid", FloatOperation value)
desiredOperation (HighEqKey, FloatValue value) = ("eq.high", FloatOperation value)
desiredOperation (LowKillKey, SwitchValue value) = ("eq.low.kill", IntOperation (fromIntegral (fromEnum value)))
desiredOperation (MidKillKey, SwitchValue value) = ("eq.mid.kill", IntOperation (fromIntegral (fromEnum value)))
desiredOperation (HighKillKey, SwitchValue value) = ("eq.high.kill", IntOperation (fromIntegral (fromEnum value)))
desiredOperation _ = error "validated desired operation has mismatched type"

actionOperation :: DeckAction -> (Text, OperationValue)
actionOperation (JumpCue cue) = ("hotcue.goto", IntOperation (fromIntegral cue))
actionOperation (BeatJump beats) = ("beatjump", FloatOperation beats)
actionOperation (BeatJumpAbsolute beat) = ("beatjump.absolute", IntOperation (fromIntegral beat))
actionOperation BeatSync = ("sync.beat", IntOperation 1)
actionOperation PhaseSync = ("sync.phase", IntOperation 1)
actionOperation TempoSync = ("sync.tempo", IntOperation 1)
actionOperation LoopIn = ("loop.in", IntOperation 1)
actionOperation LoopOut = ("loop.out", IntOperation 1)
actionOperation LoopExit = ("loop.exit", IntOperation 1)
actionOperation LoopRecall = ("loop.recall", IntOperation 1)
actionOperation Reloop = ("loop.reloop", IntOperation 1)
actionOperation LoopHalve = ("loop.halve", IntOperation 1)
actionOperation LoopDouble = ("loop.double", IntOperation 1)

transportValue :: Transport -> Int32
transportValue Stop = -1
transportValue Pause = 0
transportValue Play = 1

sendDeckRequest :: Endpoint -> DeckRequest -> IO ()
sendDeckRequest endpoint request = do
    requestId <- nextRequestId
    case encodeDeckRequestWithId requestId request of
        Left problem ->
            ioError $ userError $
                "TidalDecks: invalid request: " <> TextValue.unpack problem
        Right packet -> sendPacket endpoint packet

sendMixerRequest :: Endpoint -> MixerRequest -> IO ()
sendMixerRequest endpoint request =
    case encodeMixerRequest request of
        Left problem ->
            ioError $ userError $
                "TidalDecks: invalid request: " <> TextValue.unpack problem
        Right packet -> sendPacket endpoint packet

{-# NOINLINE requestCounter #-}
requestCounter :: IORef Int32
requestCounter = unsafePerformIO (newIORef 0)

nextRequestId :: IO Int32
nextRequestId = atomicModifyIORef' requestCounter $ \current ->
    let next = if current == maxBound then 1 else current + 1
     in (next, next)

sendPacket :: Endpoint -> ByteString -> IO ()
sendPacket endpoint packet = do
    addresses <- getAddrInfo (Just defaultHints{addrSocketType = Datagram})
        (Just (endpointHost endpoint))
        (Just (endpointPort endpoint))
    case addresses of
        [] -> ioError (userError "Unable to resolve the Mixxx OSC endpoint")
        address : _ -> bracket
            (socket (addrFamily address) Datagram (addrProtocol address))
            close
            (\datagramSocket -> do
                _ <- Socket.sendTo datagramSocket packet (addrAddress address)
                pure ())

putOscString :: Text -> Put
putOscString value = do
    let encoded = Text.encodeUtf8 value <> ByteString.singleton 0
        padding = (4 - ByteString.length encoded `mod` 4) `mod` 4
    putByteString encoded
    putByteString (ByteString.replicate padding 0)

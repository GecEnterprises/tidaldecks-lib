module Sound.TidalDecks.OSC
    ( Endpoint (..)
    , defaultEndpoint
    , encodeControlMessage
    , encodeDeckRequest
    , sendControlMessage
    , sendDeckRequest
    ) where

import Control.Exception (bracket)
import Data.Binary.Put (Put, putByteString, putFloatbe, putInt32be, runPut)
import Data.ByteString (ByteString)
import Data.ByteString qualified as ByteString
import Data.ByteString.Lazy qualified as LazyByteString
import Data.Int (Int32)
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
import Sound.TidalDecks.Control (ControlMessage (..))
import Sound.TidalDecks.DeckPlan
    ( DeckRequest
    , Transport (..)
    , ValidatedDeckRequest (..)
    , validateDeckRequest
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
encodeDeckRequest request = do
    valid <- validateDeckRequest request
    let deckNumber = fromIntegral (fromEnum (validatedDeck valid) + 1)
    pure $ LazyByteString.toStrict $ runPut $ do
        putOscString "/mixxx/tidal-decks/v1/deck/apply"
        putOscString ",isfii"
        putInt32be deckNumber
        putOscString (maybe "" id (validatedLoadCode valid))
        putFloatbe (maybe (-1) id (validatedVolume valid))
        putInt32be (maybe 2 transportValue (validatedTransport valid))
        putInt32be (maybe 0 fromIntegral (validatedCue valid))

transportValue :: Transport -> Int32
transportValue Stop = -1
transportValue Pause = 0
transportValue Play = 1

sendDeckRequest :: Endpoint -> DeckRequest -> IO ()
sendDeckRequest endpoint request =
    case encodeDeckRequest request of
        Left problem ->
            ioError $ userError $
                "TidalDecks: invalid request: " <> TextValue.unpack problem
        Right packet -> sendPacket endpoint packet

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
